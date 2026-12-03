require "pathname"

module Labs
  module PathPolicy
    module_function

    def root
      path = ENV.fetch("MEGASPLOIT_LABS_ROOT", Rails.root.join("storage/labs").to_s)
      canonical(path)
    end

    def directory(path)
      raise ArgumentError, "Lab directory must be absolute" unless Pathname.new(path.to_s).absolute?

      directory = File.realpath(path.to_s)
      raise ArgumentError, "Lab directory is outside MEGASPLOIT_LABS_ROOT" unless contained?(directory, root)
      raise ArgumentError, "Lab path must be a directory" unless File.directory?(directory)

      directory
    rescue Errno::ENOENT, Errno::ENOTDIR
      raise ArgumentError, "Lab directory does not exist"
    end

    def file(path, directory)
      relative = Pathname.new(path.to_s)
      raise ArgumentError, "Compose file paths must be relative" if relative.absolute?

      file = File.realpath(path.to_s, directory)
      raise ArgumentError, "Compose file is outside the lab directory" unless contained?(file, directory)
      raise ArgumentError, "Compose path must be a file" unless File.file?(file)

      file
    rescue Errno::ENOENT, Errno::ENOTDIR
      raise ArgumentError, "Compose file does not exist: #{path}"
    end

    def contained?(candidate, root)
      candidate == root || candidate.start_with?(root + File::SEPARATOR)
    end
    private_class_method :contained?

    def canonical(path)
      File.realpath(path.to_s)
    rescue Errno::ENOENT, Errno::ENOTDIR
      File.expand_path(path.to_s)
    end
    private_class_method :canonical
  end
end
