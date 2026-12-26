require 'rails_helper'

RSpec.describe 'Gallery permissions', type: :request do
  include Devise::Test::IntegrationHelpers

  let!(:gallery) { create :gallery, title: 'Original title' }
  let(:new_params) { { gallery: { title: 'New gallery' } } }
  let(:changed_params) { { gallery: { title: 'Changed title' } } }

  let!(:photo) { gallery.photos.create!(title: 'A photo') }
  let(:delete_photo_params) do
    { gallery: { photos_attributes: { '0' => { id: photo.id, _destroy: '1' } } } }
  end

  shared_examples 'cannot manage galleries' do
    it 'cannot open the new gallery form' do
      get new_gallery_path
      expect(response).to redirect_to(root_path)
    end

    it 'cannot create a gallery' do
      expect { post galleries_path, params: new_params }.not_to change(Gallery, :count)
      expect(response).to redirect_to(root_path)
    end

    it 'cannot open the edit gallery form' do
      get edit_gallery_path(gallery)
      expect(response).to redirect_to(root_path)
    end

    it 'cannot update a gallery' do
      patch gallery_path(gallery), params: changed_params
      expect(response).to redirect_to(root_path)
      expect(gallery.reload.title).to eq('Original title')
    end

    it 'cannot delete photos through the gallery form' do
      patch gallery_path(gallery), params: delete_photo_params
      expect(response).to redirect_to(root_path)
      expect(Photo.exists?(photo.id)).to be(true)
    end

    it 'cannot open bulk upload' do
      get bulk_upload_galleries_path
      expect(response).to redirect_to(root_path)
    end

    it 'can still view galleries' do
      get galleries_path
      expect(response).to have_http_status(:ok)

      get gallery_path(gallery)
      expect(response).to have_http_status(:ok)
    end
  end

  context 'when signed out' do
    it_behaves_like 'cannot manage galleries'
  end

  context 'when signed in without admin rights' do
    before { sign_in create(:user) }

    it_behaves_like 'cannot manage galleries'
  end

  context 'when signed in as an admin' do
    before { sign_in create(:user, :admin) }

    it 'can open the new gallery form' do
      get new_gallery_path
      expect(response).to have_http_status(:ok)
    end

    it 'can create a gallery' do
      expect { post galleries_path, params: new_params }.to change(Gallery, :count).by(1)
      expect(response).to redirect_to(gallery_path(Gallery.find_by!(title: 'New gallery')))
    end

    it 'can open the edit gallery form' do
      get edit_gallery_path(gallery)
      expect(response).to have_http_status(:ok)
    end

    it 'can update a gallery' do
      patch gallery_path(gallery), params: changed_params
      expect(gallery.reload.title).to eq('Changed title')
    end

    it 'can delete photos through the gallery form' do
      patch gallery_path(gallery), params: delete_photo_params
      expect(Photo.exists?(photo.id)).to be(false)
    end
  end
end
