require "yaml"

module Labs
  class Repository
    Entry = Struct.new(:directory, :definition, :lab, :error, keyword_init: true) do
      def name
        definition&.name || File.basename(directory)
      end

      def project_name
        definition&.project_name
      end
    end
    Result = Struct.new(:created, :updated, :errors, keyword_init: true)

    def available
      definition_files.map do |file|
        definition = Definition.new(file)
        Entry.new(directory: File.dirname(file), definition: definition, lab: Lab.find_by(project_name: definition.project_name))
      rescue ArgumentError, Psych::Exception => e
        Entry.new(directory: File.dirname(file), error: e.message)
      end
    end

    def load_all
      created = 0
      updated = 0
      errors = []

      available.each do |entry|
        next errors << "#{entry.name}: #{entry.error}" if entry.error
        next errors << "#{entry.name}: an operation is already running" if entry.lab&.operation_in_progress?

        begin
          _lab, new_record = import(entry.definition)
          new_record ? created += 1 : updated += 1
        rescue ActiveRecord::RecordInvalid, ArgumentError => e
          errors << "#{entry.name}: #{e.message}"
        end
      end

      Result.new(created: created, updated: updated, errors: errors)
    end

    private

    def definition_files
      Dir.glob(File.join(Labs::PathPolicy.root, "*", "lab.yml")).sort.select { |path| File.file?(path) }
    end

    def import(definition)
      lab = Lab.find_or_initialize_by(project_name: definition.project_name)
      new_record = lab.new_record?

      lab.with_lock do
        raise ArgumentError, "an operation is already running" if lab.operation_in_progress?

        lab.assign_attributes(definition.lab_attributes)
        lab.save!
        definition.targets.each do |attributes|
          target = lab.lab_targets.find_or_initialize_by(name: attributes.fetch("name"))
          target.assign_attributes(attributes)
          target.save!
        end
      end

      [ lab, new_record ]
    end

    class Definition
      TOP_LEVEL_KEYS = %w[name description project_name compose_files services exploit_stop_services verification targets].freeze
      TARGET_KEYS = %w[name host port scheme purpose expected_version health_path compose_service].freeze
      VERIFICATION_KEYS = %w[module action options].freeze

      attr_reader :name, :project_name

      def initialize(path)
        @directory = Labs::PathPolicy.directory(File.dirname(path))
        file = Labs::PathPolicy.file("lab.yml", @directory)
        @config = YAML.safe_load_file(file, permitted_classes: [], aliases: false)
        raise ArgumentError, "lab.yml must contain a mapping" unless @config.is_a?(Hash)

        validate_keys(@config, TOP_LEVEL_KEYS, "lab.yml")
        @name = required_string(@config, "name")
        @project_name = required_string(@config, "project_name")
      end

      def lab_attributes
        {
          name: name,
          description: optional_string(@config, "description"),
          working_directory: @directory,
          project_name: project_name,
          compose_files_text: string_array(@config, "compose_files", required: true).join(" "),
          services_text: string_array(@config, "services").join(" "),
          exploit_stop_services_text: string_array(@config, "exploit_stop_services").join(" ")
        }.merge(verification_attributes)
      end

      def targets
        value = @config.fetch("targets")
        raise ArgumentError, "targets must be a non-empty array" unless value.is_a?(Array) && value.any?

        value.map do |target|
          raise ArgumentError, "each target must be a mapping" unless target.is_a?(Hash)

          validate_keys(target, TARGET_KEYS, "target")
          {
            "name" => required_string(target, "name"),
            "host" => required_string(target, "host"),
            "port" => target.fetch("port"),
            "scheme" => optional_string(target, "scheme") || "http",
            "purpose" => required_string(target, "purpose"),
            "expected_version" => optional_string(target, "expected_version"),
            "health_path" => optional_string(target, "health_path") || "/",
            "compose_service" => optional_string(target, "compose_service")
          }
        end
      end

      private

      def verification_attributes
        verification = @config["verification"]
        return { verification_module: nil, verification_action: "exploit", verification_options_text: "" } if verification.nil?
        raise ArgumentError, "verification must be a mapping" unless verification.is_a?(Hash)

        validate_keys(verification, VERIFICATION_KEYS, "verification")
        options = verification.fetch("options", {})
        raise ArgumentError, "verification options must be a mapping" unless options.is_a?(Hash)

        lines = options.map do |name, value|
          unless name.is_a?(String) && [ String, Numeric, TrueClass, FalseClass ].any? { |type| value.is_a?(type) }
            raise ArgumentError, "verification options must contain scalar NAME=value entries"
          end
          "#{name}=#{value}"
        end

        {
          verification_module: required_string(verification, "module"),
          verification_action: optional_string(verification, "action") || "exploit",
          verification_options_text: lines.join("\n") + (lines.any? ? "\n" : "")
        }
      end

      def validate_keys(hash, allowed, context)
        unknown = hash.keys - allowed
        raise ArgumentError, "#{context} contains unsupported keys: #{unknown.join(", ")}" if unknown.any?
      end

      def required_string(hash, key)
        value = optional_string(hash, key)
        raise ArgumentError, "#{key} must be a non-empty string" if value.blank?

        value
      end

      def optional_string(hash, key)
        value = hash[key]
        return if value.nil?
        raise ArgumentError, "#{key} must be a string" unless value.is_a?(String)

        value
      end

      def string_array(hash, key, required: false)
        value = hash.fetch(key, [])
        unless value.is_a?(Array) && value.all? { |item| item.is_a?(String) } && (!required || value.any?)
          raise ArgumentError, "#{key} must be #{required ? "a non-empty" : "an"} array of strings"
        end

        value
      end
    end
  end
end
