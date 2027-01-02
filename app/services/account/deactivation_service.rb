module Account
  # Service for user deactivation and reactivation.
  # Sentinel email format: deactivated+{user_id}+{16 hex}@deactivated.invalid (RFC 2606 invalid TLD).
  class DeactivationService
    def self.call(user:, performer:, reason: nil, self_deactivated: false)
      original_email = user.email
      ActiveRecord::Base.transaction do
        DeactivatedUser.find_or_create_by!(user: user) do |deactivated|
          deactivated.update!(
            original_email: original_email,
            reason: reason,
            deactivated_by: performer,
            deactivated_at: Time.current,
          )
        end
        user.update_column(:email, sentinel_email_for(user))
      end

      Events::Recorder.record(
        event_name: "user_deactivated",
        user: performer,
        metadata: {
          target_user_id: user.id,
          self_deactivated: self_deactivated,
        },
      )
    end

    def self.reactivate(user:, performer:, new_email: nil)
      deactivation = DeactivatedUser.find_by(user_id: user.id)
      return unless deactivation

      target_email = new_email.presence || deactivation.original_email
      ActiveRecord::Base.transaction do
        user.update!(email: target_email)
        DeactivatedUser.where(user_id: user.id).delete_all
      end

      Events::Recorder.record(
        event_name: "user_reactivated",
        user: performer,
        metadata: {
          target_user_id: user.id,
        },
      )
    end

    def self.sentinel_email_for(user)
      "deactivated+#{user.id}+#{SecureRandom.hex(8)}@deactivated.invalid"
    end
  end
end
