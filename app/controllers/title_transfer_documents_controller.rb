class TitleTransferDocumentsController < ApplicationController
  before_action :ensure_admin
  before_action :set_title_transfer
  before_action :set_document, only: [:destroy, :download]

  def create
    uploaded_file = params.dig(:title_transfer_document, :file)
    document_type = params.dig(:title_transfer_document, :document_type).to_s

    if uploaded_file.blank?
      flash[:alert] = 'Please choose a file to upload.'
      redirect_to @title_transfer
      return
    end

    @title_transfer.with_lock do
      if @title_transfer.completed?
        flash[:alert] = 'Cannot upload documents to a completed title transfer.'
        redirect_to @title_transfer
        return
      end

      document = TitleTransferDocument.build_from_upload(
        title_transfer: @title_transfer,
        document_type: document_type,
        uploaded_file: uploaded_file
      )

      if document.save
        TitleTransfers::Recalculate.new(@title_transfer).call
        flash[:notice] = "Uploaded #{document.filename}."
      else
        flash[:alert] = document.errors.full_messages.to_sentence
      end
    end

    redirect_to @title_transfer
  end

  def destroy
    @title_transfer.with_lock do
      if @title_transfer.completed?
        flash[:alert] = 'Cannot remove documents from a completed title transfer.'
        redirect_to @title_transfer
        return
      end

      filename = @document.filename
      @document.destroy!
      TitleTransfers::Recalculate.new(@title_transfer).call
      flash[:notice] = "Removed #{filename}."
    end

    redirect_to @title_transfer
  end

  def download
    send_data @document.file_data,
              filename: @document.filename,
              type: @document.content_type,
              disposition: 'attachment'
  end

  private

  def set_title_transfer
    @title_transfer = TitleTransfer.find(params[:title_transfer_id])
  rescue ActiveRecord::RecordNotFound
    flash[:error] = 'Title transfer record not found.'
    redirect_to title_transfers_path
  end

  def set_document
    @document = @title_transfer.documents.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    flash[:error] = 'Document not found.'
    redirect_to @title_transfer
  end
end
