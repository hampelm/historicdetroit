require 'rails_helper'

RSpec.feature 'Editing a gallery in the admin section', type: :feature do
  let!(:old_gallery) { create(:gallery, title: 'Old gallery') }
  let!(:new_gallery) { create(:gallery, title: 'New gallery') }

  before do
    %w[a1 a2 a3 a4 a5].each { |title| old_gallery.photos.create!(title: title) }
    %w[b1 b2].each { |title| new_gallery.photos.create!(title: title) }

    sign_in create(:user, :admin)
    visit "/admin/gallery/#{old_gallery.id}/edit"
  end

  def titles(gallery)
    gallery.photos.reload.map(&:title)
  end

  scenario 'each photo shows the gallery it is in' do
    expect(page).to have_select('gallery[photos_attributes][0][gallery_id]', selected: 'Old gallery')
  end

  scenario 'photos can be moved to another gallery' do
    select 'New gallery', from: 'gallery[photos_attributes][0][gallery_id]'
    select 'New gallery', from: 'gallery[photos_attributes][2][gallery_id]'
    click_button 'Save', match: :first

    expect(titles(new_gallery)).to eq %w[b1 b2 a1 a3]
    expect(titles(old_gallery)).to eq %w[a2 a4 a5]
  end

  scenario 'saving without moving anything leaves the photos alone' do
    click_button 'Save', match: :first

    expect(titles(old_gallery)).to eq %w[a1 a2 a3 a4 a5]
    expect(titles(new_gallery)).to eq %w[b1 b2]
  end
end
