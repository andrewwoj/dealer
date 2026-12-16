class CreateTitleTransferDocuments < ActiveRecord::Migration[5.1]
  def change
    create_table :title_transfer_documents do |t|
      t.references :title_transfer, null: false, foreign_key: true
      t.string :document_type, null: false
      t.string :filename, null: false
      t.string :content_type, null: false
      t.integer :byte_size, null: false
      t.binary :file_data, null: false

      t.timestamps
    end

    add_index :title_transfer_documents, [:title_transfer_id, :document_type],
              name: 'index_title_transfer_docs_on_transfer_and_type'
  end
end
