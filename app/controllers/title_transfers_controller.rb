class TitleTransfersController < ApplicationController
  before_action :ensure_admin
  before_action :set_title_transfer, only: [:show, :edit, :update, :complete]
  before_action :load_form_collections, only: [:new, :create, :edit, :update]

  def index
    @status_filter = params[:status].presence
    @jurisdiction_filter = params[:jurisdiction_code].presence
    @title_transfers = TitleTransfer
      .includes(:vehicle)
      .recent
      .by_status(@status_filter)
      .by_jurisdiction(@jurisdiction_filter)
  end

  def show
    @evaluation = @title_transfer.evaluate_rules
    @rule = @evaluation.jurisdiction
    required_types = @evaluation.document_requirements.map(&:document_type)
    @additional_documents = @title_transfer.documents.without_file_data.recent.where.not(document_type: required_types)
  end

  def new
    @title_transfer = TitleTransfer.new(
      purchase_date: Date.current,
      title_type: 'mso'
    )
    prefill_from_vehicle(params[:vehicle_id]) if params[:vehicle_id].present?
    @selected_rule = @title_transfer.rule
  end

  def create
    @title_transfer = TitleTransfers::Create.new(
      title_transfer_params,
      uploaded_documents: uploaded_documents_params
    ).call

    if @title_transfer.persisted?
      flash[:notice] = if @title_transfer.compliant?
                         "Title transfer created and passed all #{@title_transfer.jurisdiction_name} governing rules."
                       else
                         "Title transfer created. Review the #{@title_transfer.jurisdiction_name} compliance checklist below."
                       end
      redirect_to @title_transfer
    else
      @selected_rule = @title_transfer.rule
      render :new
    end
  end

  def edit
    if @title_transfer.completed?
      flash[:alert] = 'Completed title transfers cannot be edited.'
      redirect_to @title_transfer
      return
    end
    @selected_rule = @title_transfer.rule
  end

  def update
    if TitleTransfers::Update.new(
      @title_transfer,
      title_transfer_params,
      uploaded_documents: uploaded_documents_params
    ).call
      flash[:notice] = if @title_transfer.compliant?
                         "Ruleset check passed for #{@title_transfer.jurisdiction_name}. Ready to complete."
                       else
                         "Title transfer updated and re-checked against #{@title_transfer.jurisdiction_name} rules."
                       end
      redirect_to @title_transfer
    else
      @selected_rule = @title_transfer.rule
      render :edit
    end
  end

  def complete
    archive_vehicle = params[:archive_vehicle] != '0'
    if TitleTransfers::Complete.new(@title_transfer, archive_vehicle: archive_vehicle).call
      flash[:notice] = "Title transfer for #{@title_transfer.jurisdiction_name} marked complete."
    else
      flash[:alert] = @title_transfer.errors.full_messages.to_sentence
    end
    redirect_to @title_transfer
  end

  def rules
    @country_filter = params[:country].presence
    @query = params[:q].to_s.strip
    @rules = TitleTransfers::Ruleset.all
    @rules = @rules.select { |r| r.country == @country_filter } if @country_filter
    if @query.present?
      downcased = @query.downcase
      @rules = @rules.select do |r|
        r.name.downcase.include?(downcased) ||
          r.code.downcase.include?(downcased) ||
          r.agency.downcase.include?(downcased)
      end
    end
  end

  def rule_details
    rule = TitleTransfers::Ruleset.find(params[:jurisdiction_code])
    if rule
      title_type = TitleTransfer::TITLE_TYPES.include?(params[:title_type]) ? params[:title_type] : 'mso'
      has_lien = ActiveModel::Type::Boolean.new.cast(params[:has_lien])
      render json: rule.to_h.merge(
        required_documents: rule.required_documents(title_type: title_type, has_lien: has_lien)
      )
    else
      render json: { error: 'Jurisdiction not found' }, status: :not_found
    end
  end

  private

  def set_title_transfer
    @title_transfer = TitleTransfer.includes(:vehicle).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    flash[:error] = 'Title transfer record not found.'
    redirect_to title_transfers_path
  end

  def load_form_collections
    @available_vehicles = Vehicle.active.order(:year, :model, :trim)
    if @title_transfer&.vehicle && !@available_vehicles.include?(@title_transfer.vehicle)
      @available_vehicles = [@title_transfer.vehicle] + @available_vehicles.to_a
    end
    @jurisdiction_options = TitleTransfers::Ruleset.grouped_options_for_select
    @existing_documents_by_type = if @title_transfer&.persisted?
                                    @title_transfer.documents.without_file_data.recent.group_by(&:document_type)
                                  else
                                    {}
                                  end
  end

  def prefill_from_vehicle(vehicle_id)
    vehicle = Vehicle.find_by(id: vehicle_id)
    return unless vehicle

    @title_transfer.vehicle = vehicle
    @title_transfer.sale_price = vehicle.asking_price if vehicle.asking_price.present?
    @title_transfer.odometer_reading = vehicle.mileage if vehicle.mileage.present?
    @title_transfer.title_type = vehicle.mileage.to_i > 100 ? 'existing_title' : 'mso'
  end

  def title_transfer_params
    params.require(:title_transfer).permit(
      :vehicle_id, :buyer_name, :buyer_email, :buyer_phone,
      :buyer_address, :buyer_city, :jurisdiction_code, :buyer_postal_code,
      :purchase_date, :sale_price, :odometer_reading, :title_type,
      :has_lien, :lienholder_name,
      :title_document_verified, :bill_of_sale_signed, :odometer_disclosure_signed,
      :notarization_completed, :lien_release_verified, :vin_inspection_completed,
      :safety_inspection_completed, :proof_of_insurance_verified, :customs_riv_cleared,
      :notes
    )
  end

  def uploaded_documents_params
    raw = params.dig(:title_transfer, :uploaded_documents)
    return {} unless raw.respond_to?(:permit)

    raw.permit(*TitleTransferDocument::DOCUMENT_TYPES).to_h
  end
end
