require 'rails_helper'

RSpec.describe TitleTransferDocumentsController, type: :controller do
  let(:vehicle) { create(:vehicle) }
  let(:transfer) { create(:title_transfer, vehicle: vehicle, jurisdiction_code: 'CA') }
  let(:pdf_upload) do
    Rack::Test::UploadedFile.new(
      StringIO.new('%PDF-1.4 demo content'),
      'application/pdf',
      true,
      original_filename: 'reg397.pdf'
    )
  end

  context 'non-admin users' do
    it 'prevents unauthenticated and non-admin users from uploading, deleting, or downloading documents' do
      doc = create(:title_transfer_document, title_transfer: transfer)

      post :create, params: {
        title_transfer_id: transfer.id,
        title_transfer_document: { document_type: 'title_application', file: pdf_upload }
      }
      expect(response).to redirect_to(root_url)
      expect(flash[:error]).to match(/^You are not an admin/)

      get :download, params: { title_transfer_id: transfer.id, id: doc.id }
      expect(response).to redirect_to(root_url)

      delete :destroy, params: { title_transfer_id: transfer.id, id: doc.id }
      expect(response).to redirect_to(root_url)
    end
  end

  context 'admin users' do
    login_admin

    describe 'POST #create' do
      it 'uploads a document and transitions the transfer to compliant once all required state documents are present' do
        required_types = transfer.rule.required_documents.map { |d| d[:document_type] }

        required_types[0...-1].each do |doc_type|
          create(:title_transfer_document, title_transfer: transfer, document_type: doc_type)
        end

        expect do
          post :create, params: {
            title_transfer_id: transfer.id,
            title_transfer_document: { document_type: required_types.last, file: pdf_upload }
          }
        end.to change(TitleTransferDocument, :count).by(1)

        expect(response).to redirect_to(transfer)
        expect(transfer.reload.status).to eq('compliant')
      end

      it 'rejects missing file uploads' do
        post :create, params: {
          title_transfer_id: transfer.id,
          title_transfer_document: { document_type: 'title_application' }
        }

        expect(response).to redirect_to(transfer)
        expect(flash[:alert]).to eq('Please choose a file to upload.')
      end

      it 'refuses uploads to a completed transfer' do
        completed = create(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'CA', status: 'completed', completed_at: Time.current)

        expect do
          post :create, params: {
            title_transfer_id: completed.id,
            title_transfer_document: { document_type: 'supporting_document', file: pdf_upload }
          }
        end.not_to change(TitleTransferDocument, :count)

        expect(flash[:alert]).to match(/completed title transfer/)
      end
    end

    describe 'GET #download' do
      it 'streams the uploaded document as an attachment' do
        doc = create(:title_transfer_document, title_transfer: transfer, filename: 'bill_of_sale.pdf', file_data: '%PDF-1.4 test')
        get :download, params: { title_transfer_id: transfer.id, id: doc.id }

        expect(response).to have_http_status(:ok)
        expect(response.headers['Content-Disposition']).to include('attachment')
        expect(response.headers['Content-Disposition']).to include('bill_of_sale.pdf')
        expect(response.body).to eq('%PDF-1.4 test')
      end
    end

    describe 'DELETE #destroy' do
      it 'removes the document and reverts a compliant transfer back to pending_requirements' do
        compliant_transfer = create(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'CA', status: 'compliant')
        doc = compliant_transfer.documents.first

        expect do
          delete :destroy, params: { title_transfer_id: compliant_transfer.id, id: doc.id }
        end.to change(TitleTransferDocument, :count).by(-1)

        expect(response).to redirect_to(compliant_transfer)
        expect(compliant_transfer.reload.status).to eq('pending_requirements')
      end
    end
  end
end
