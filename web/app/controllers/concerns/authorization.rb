module Authorization
  extend ActiveSupport::Concern

  private

  def require_admin
    redirect_to root_path, alert: "Administrator access is required." unless Current.user.admin?
  end

  def require_operator
    return if Current.user.operator? || Current.user.admin?

    redirect_to root_path, alert: "Operator access is required."
  end
end
