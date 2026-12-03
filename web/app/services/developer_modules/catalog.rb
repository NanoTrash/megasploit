require "pathname"

module DeveloperModules
  class Catalog
    TYPE_DIRECTORIES = {
      "exploits" => "exploit",
      "auxiliary" => "auxiliary",
      "post" => "post"
    }.freeze
    FULLNAME_PATTERN = /\A[a-z0-9_]+\/[a-z0-9_\/]+\z/

    def initialize(root = nil)
      @root = Pathname.new(root || ENV.fetch("MEGASPLOIT_MODULES_ROOT", Rails.root.join("storage/modules").to_s)).expand_path
    end

    def entries
      TYPE_DIRECTORIES.flat_map do |directory, type|
        base = @root.join(directory)
        next [] unless base.directory?

        Dir.glob(base.join("**", "*.rb").to_s).sort.filter_map do |path|
          next unless File.file?(path)

          reference = Pathname.new(path).relative_path_from(base).sub_ext("").to_s
          fullname = "#{type}/#{reference}"
          next unless fullname.match?(FULLNAME_PATTERN)

          MsfRpc::ModuleEntry.new(
            type: type,
            name: File.basename(reference).humanize,
            fullname: fullname,
            rank: nil,
            disclosure_date: nil
          )
        end
      end.sort_by(&:fullname)
    end

    def select(entries, query: "", metadata: nil)
      metadata_by_fullname = (metadata || []).index_by(&:fullname)
      needle = query.to_s.strip.downcase

      entries.filter_map do |entry|
        remote = metadata_by_fullname[entry.fullname]
        next if needle.present? && !"#{entry.fullname} #{entry.name}".downcase.include?(needle)
        next entry unless remote

        entry.with(name: remote.name, rank: remote.rank, disclosure_date: remote.disclosure_date)
      end
    end
  end
end
