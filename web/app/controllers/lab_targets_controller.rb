class LabTargetsController < ApplicationController
  before_action :set_lab
  before_action :set_target, only: [ :edit, :update, :destroy ]

  def new
    @target = @lab.lab_targets.new(scheme: "http", purpose: "vulnerable", health_path: "/")
  end

  def create
    @target = @lab.lab_targets.new(target_params)

    if @target.save
      redirect_to @lab, notice: "Lab target saved."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @target.update(target_params)
      redirect_to @lab, notice: "Lab target updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @target.destroy!
    redirect_to @lab, notice: "Lab target removed."
  end

  private

  def set_lab
    @lab = Lab.find(params[:lab_id])
  end

  def set_target
    @target = @lab.lab_targets.find(params[:id])
  end

  def target_params
    params.require(:lab_target).permit(:name, :host, :port, :scheme, :purpose, :expected_version, :compose_service, :health_path, :target_scope_id)
  end
end
