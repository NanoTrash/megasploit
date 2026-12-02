class TargetScopesController < ApplicationController
  before_action :require_admin

  def index
    @target_scopes = TargetScope.includes(:creator).order(:name)
  end

  def new
    @target_scope = TargetScope.new
  end

  def create
    @target_scope = Current.user.target_scopes.build(target_scope_params)

    if @target_scope.save
      AuditEvent.create!(
        user: Current.user,
        auditable: @target_scope,
        action: "target_scope.created",
        metadata: {
          name: @target_scope.name,
          targets: @target_scope.targets_text,
          ports: @target_scope.ports_text
        }
      )
      redirect_to target_scopes_path, notice: "Target scope created."
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def target_scope_params
    params.require(:target_scope).permit(:name, :targets_text, :ports_text, :enabled)
  end
end
