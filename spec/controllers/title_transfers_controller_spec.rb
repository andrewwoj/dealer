# == Schema Information
#
# Table name: title_transfers
#
#  id                          :integer          not null, primary key
#  vehicle_id                  :integer          not null
#  buyer_name                  :string           not null
#  buyer_email                 :string
#  buyer_phone                 :string
#  buyer_address               :string           not null
#  buyer_city                  :string           not null
#  jurisdiction_code           :string           not null
#  buyer_postal_code           :string           not null
#  purchase_date               :date             not null
#  sale_price_cents            :integer          not null
#  odometer_reading            :integer          not null
#  title_type                  :string           default("mso"), not null
#  has_lien                    :boolean          default(FALSE), not null
#  lienholder_name             :string
#  title_document_verified     :boolean          default(FALSE), not null
#  bill_of_sale_signed         :boolean          default(FALSE), not null
#  odometer_disclosure_signed  :boolean          default(FALSE), not null
#  notarization_completed      :boolean          default(FALSE), not null
#  lien_release_verified       :boolean          default(FALSE), not null
#  vin_inspection_completed    :boolean          default(FALSE), not null
#  safety_inspection_completed :boolean          default(FALSE), not null
#  proof_of_insurance_verified :boolean          default(FALSE), not null
#  customs_riv_cleared         :boolean          default(FALSE), not null
#  status                      :string           default("pending_requirements"), not null
#  filing_deadline             :date
#  title_fee_cents             :integer          default(0), not null
#  compliance_summary          :text
#  completed_at                :datetime
#  notes                       :text
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#
# Indexes
#
#  index_title_transfers_on_jurisdiction_code  (jurisdiction_code)
#  index_title_transfers_on_status             (status)
#  index_title_transfers_on_vehicle_id         (vehicle_id)
#

require 'rails_helper'

RSpec.describe TitleTransfersController, type: :controller do
  let(:vehicle) { create(:vehicle, asking_price_cents: 7_890_000, mileage: 19) }

  context 'non-admin users' do
    it 'prevents unauthenticated and non-admin users from accessing title transfer actions' do
      transfer = create(:title_transfer, vehicle: vehicle, jurisdiction_code: 'CA')

      get :index
      expect(response).to redirect_to(root_url)
      expect(flash[:error]).to match(/^You are not an admin/)

      get :show, params: { id: transfer.id }
      expect(response).to redirect_to(root_url)

      get :new
      expect(response).to redirect_to(root_url)

      post :create, params: { title_transfer: { vehicle_id: vehicle.id } }
      expect(response).to redirect_to(root_url)

      get :edit, params: { id: transfer.id }
      expect(response).to redirect_to(root_url)

      patch :update, params: { id: transfer.id, title_transfer: { buyer_name: 'Blocked' } }
      expect(response).to redirect_to(root_url)

      patch :complete, params: { id: transfer.id }
      expect(response).to redirect_to(root_url)

      get :rules
      expect(response).to redirect_to(root_url)

      get :rule_details, params: { jurisdiction_code: 'CA', format: :json }
      expect(response).to redirect_to(root_url)
    end
  end

  context 'admin users' do
    login_admin

    describe 'GET #index' do
    it 'renders the index template and lists title transfers' do
      transfer = create(:title_transfer, vehicle: vehicle, jurisdiction_code: 'CA')
      get :index
      expect(response).to render_template(:index)
      expect(assigns(:title_transfers)).to include(transfer)
    end

    it 'filters by status and jurisdiction_code' do
      ca_transfer = create(:title_transfer, vehicle: vehicle, jurisdiction_code: 'CA', status: 'compliant')
      on_transfer = create(:title_transfer, vehicle: vehicle, jurisdiction_code: 'ON', status: 'pending_requirements')

      get :index, params: { jurisdiction_code: 'ON', status: 'pending_requirements' }
      expect(assigns(:title_transfers)).to contain_exactly(on_transfer)
      expect(assigns(:title_transfers)).not_to include(ca_transfer)
    end
  end

  describe 'GET #new' do
    it 'prefills sale_price and odometer_reading when vehicle_id is provided' do
      get :new, params: { vehicle_id: vehicle.id }
      expect(response).to render_template(:new)
      expect(assigns(:title_transfer).vehicle).to eq(vehicle)
      expect(assigns(:title_transfer).odometer_reading).to eq(19)
    end
  end

  describe 'POST #create' do
    def sample_upload(name = 'doc.pdf')
      Rack::Test::UploadedFile.new(
        StringIO.new('%PDF-1.4 sample content'),
        'application/pdf',
        true,
        original_filename: name
      )
    end

    let(:ohio_required_uploads) do
      {
        title_application: sample_upload('bmv3774.pdf'),
        mso_document: sample_upload('mso.pdf'),
        bill_of_sale: sample_upload('bill_of_sale.pdf'),
        odometer_disclosure: sample_upload('odometer.pdf'),
        notarized_title: sample_upload('notary.pdf'),
        vin_inspection: sample_upload('vin_inspection.pdf'),
        proof_of_insurance: sample_upload('insurance.pdf')
      }
    end

    let(:valid_params) do
      {
        vehicle_id: vehicle.id,
        buyer_name: 'Alex Morgan',
        buyer_address: '100 Main St',
        buyer_city: 'Columbus',
        jurisdiction_code: 'OH',
        buyer_postal_code: '43215',
        purchase_date: Date.current,
        sale_price: '78900.00',
        odometer_reading: 19,
        title_type: 'mso',
        title_document_verified: true,
        bill_of_sale_signed: true,
        odometer_disclosure_signed: true,
        proof_of_insurance_verified: true
      }
    end

    it 'blocks creating a transfer when required state documents are not uploaded' do
      expect do
        post :create, params: { title_transfer: valid_params }
      end.not_to change(TitleTransfer, :count)

      expect(response).to render_template(:new)
      expect(assigns(:title_transfer).errors[:base].join).to include('Required Ohio documents must be uploaded before proceeding')
    end

    it 'creates a compliant transfer as soon as all required state documents are uploaded' do
      expect do
        post :create, params: {
          title_transfer: valid_params.merge(uploaded_documents: ohio_required_uploads)
        }
      end.to change(TitleTransfer, :count).by(1)

      transfer = TitleTransfer.last
      expect(transfer.documents.count).to eq(7)
      expect(transfer.status).to eq('compliant')
      expect(transfer.filing_deadline).to eq(Date.current + 30.days)
      expect(response).to redirect_to(transfer)
    end

    it 'creates a pending transfer when all required documents are uploaded but purchase date is overdue' do
      post :create, params: {
        title_transfer: valid_params.merge(
          purchase_date: Date.current - 45.days,
          uploaded_documents: ohio_required_uploads
        )
      }

      transfer = TitleTransfer.last
      expect(transfer.status).to eq('pending_requirements')
      expect(transfer.documents.count).to eq(7)
      expect(response).to redirect_to(transfer)
    end
  end

  describe 'PATCH #update' do
    it 'requires re-uploading documents when switching to a different vehicle and preserves supporting documents' do
      other_vehicle = create(:vehicle)
      transfer = create(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'CA', status: 'compliant')
      supporting = create(:title_transfer_document, title_transfer: transfer, document_type: 'supporting_document', filename: 'buyer_id.pdf')

      patch :update, params: {
        id: transfer.id,
        title_transfer: {
          vehicle_id: other_vehicle.id
        }
      }

      expect(response).to render_template(:edit)
      expect(assigns(:title_transfer).errors[:base].join).to include('Required California documents must be uploaded before proceeding')
      expect(transfer.reload.vehicle_id).to eq(vehicle.id)

      ca_uploads = %w[title_application mso_document bill_of_sale odometer_disclosure proof_of_insurance].each_with_object({}) do |type, hash|
        hash[type] = uploaded_sample("#{type}.pdf")
      end

      patch :update, params: {
        id: transfer.id,
        title_transfer: {
          vehicle_id: other_vehicle.id,
          uploaded_documents: ca_uploads
        }
      }

      expect(response).to redirect_to(transfer)
      expect(transfer.reload.vehicle_id).to eq(other_vehicle.id)
      expect(transfer.documents.pluck(:id)).to include(supporting.id)
    end

    it 'refuses to update a transfer that was completed concurrently' do
      transfer = create(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'CA', status: 'compliant')
      stale_copy = TitleTransfer.find(transfer.id)

      TitleTransfers::Complete.new(transfer).call
      result = TitleTransfers::Update.new(stale_copy, buyer_name: 'Changed').call

      expect(result).to be(false)
      expect(transfer.reload.status).to eq('completed')
      expect(transfer.buyer_name).not_to eq('Changed')
    end
  end

  describe 'PATCH #complete' do
    it 'blocks completion when required state documents are missing' do
      transfer = create(:title_transfer, vehicle: vehicle, jurisdiction_code: 'CA')
      patch :complete, params: { id: transfer.id }

      transfer.reload
      expect(transfer.status).to eq('pending_requirements')
      expect(transfer.completed_at).to be_nil
      expect(vehicle.reload.active).to be(true)
      expect(flash[:alert]).to match(/Cannot complete title transfer/)
    end

    it 'blocks completion when a required state rule fails (e.g. overdue filing window)' do
      transfer = create(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'OH', purchase_date: Date.current - 45.days)
      patch :complete, params: { id: transfer.id }

      transfer.reload
      expect(transfer.status).to eq('pending_requirements')
      expect(transfer.completed_at).to be_nil
      expect(vehicle.reload.active).to be(true)
      expect(flash[:alert]).to match(/Statutory Filing Window/)
    end

    it 'completes the transfer and archives the vehicle when all rules and required documents pass' do
      transfer = create(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'CA', status: 'compliant')
      patch :complete, params: { id: transfer.id, archive_vehicle: '1' }

      transfer.reload
      expect(transfer.status).to eq('completed')
      expect(transfer.completed_at).to be_present
      expect(vehicle.reload.active).to be(false)
    end
  end

  describe 'GET #rules' do
    it 'renders all 63 jurisdictions and supports filtering by country' do
      get :rules
      expect(response).to render_template(:rules)
      expect(assigns(:rules).size).to eq(63)

      get :rules, params: { country: 'CA' }
      expect(assigns(:rules).size).to eq(13)
    end
  end

  describe 'GET #rule_details' do
    it 'returns JSON for a valid state or Canadian province' do
      get :rule_details, params: { jurisdiction_code: 'ON', format: :json }
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body['name']).to eq('Ontario')
      expect(body['customs_riv_required']).to be(true)
    end

    it 'returns 404 for an unknown code' do
      get :rule_details, params: { jurisdiction_code: 'ZZ', format: :json }
      expect(response).to have_http_status(:not_found)
    end
  end
  end
end
