module Account
  class DeactivationsController < ApplicationController
    before_action :set_user
    before_action :reject_admin_capable_user
    before_action :confirm_deactivation, only: :create
    before_action :challenge_password, only: :create

    def new; end

    def create
      if run_deactivation
        reset_session
        redirect_to login_path, notice: I18n.t("controllers.account/deactivations.create.success")
      else
        @user.errors.add(:base, I18n.t("controllers.account/deactivations.create.failure"))
        render :new, status: :unprocessable_content
      end
    end

    private

      def deactivation_params
        params.expect(user: %i[reason password_challenge])
      end

      def run_deactivation
        Account::DeactivationService.call(
          user: @user,
          performer: @user,
          reason: params.dig(:user, :reason),
          self_deactivated: true,
        )
      end

      def set_user
        @user = current_user
      end

      def reject_admin_capable_user
        return unless current_user&.can_read?("Admin")

        redirect_to user_path,
                    alert: I18n.t("controllers.account/deactivations.admin_blocked")
      end

      def confirm_deactivation
        return if params[:confirm_deactivation].present?

        @user.errors.add(:base, I18n.t("controllers.account/deactivations.create.confirmation_required"))
        render :new, status: :unprocessable_content
      end

      def challenge_password
        return if @user.authenticate(params.dig(:user, :password_challenge))

        @user.errors.add(:password_challenge, :blank)
        render :new, status: :unprocessable_content
      end
  end
end
