Rails.application.configure do
  encryption = config.active_record.encryption
  encryption.primary_key = ENV["ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY"].presence || Rails.application.credentials.dig(:active_record_encryption, :primary_key)
  encryption.deterministic_key = ENV["ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY"].presence || Rails.application.credentials.dig(:active_record_encryption, :deterministic_key)
  encryption.key_derivation_salt = ENV["ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT"].presence || Rails.application.credentials.dig(:active_record_encryption, :key_derivation_salt)

  if Rails.env.local?
    encryption.primary_key ||= "local-only-primary-key-not-for-production"
    encryption.deterministic_key ||= "local-only-deterministic-key-not-for-production"
    encryption.key_derivation_salt ||= "local-only-key-derivation-salt-not-for-production"
  end

  missing = %i[primary_key deterministic_key key_derivation_salt].select { |key| encryption.public_send(key).blank? }
  raise "Missing Active Record encryption configuration: #{missing.join(', ')}" if missing.any?
end
