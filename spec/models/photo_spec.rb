require 'rails_helper'

RSpec.describe Photo, type: :model do
  let(:old_gallery) { create(:gallery) }
  let(:new_gallery) { create(:gallery) }

  before do
    %w[a1 a2 a3 a4 a5].each { |title| old_gallery.photos.create!(title: title) }
    %w[b1 b2 b3].each { |title| new_gallery.photos.create!(title: title) }
  end

  def order_of(gallery)
    gallery.photos.reload.map { |photo| [photo.title, photo.position] }
  end

  def photo(title)
    Photo.find_by!(title: title)
  end

  describe 'moving to another gallery' do
    it 'goes to the end and closes the gap it leaves' do
      photo('a2').update!(gallery: new_gallery)

      expect(order_of(new_gallery)).to eq [['b1', 1], ['b2', 2], ['b3', 3], ['a2', 4]]
      expect(order_of(old_gallery)).to eq [['a1', 1], ['a3', 2], ['a4', 3], ['a5', 4]]
    end

    it 'goes to the end when the form submits the old position' do
      photo('a2').update!(gallery_id: new_gallery.id.to_s, position: '2')

      expect(order_of(new_gallery).last).to eq ['a2', 4]
    end

    it 'uses a new position when one is given' do
      photo('a3').update!(gallery: new_gallery, position: 1)

      expect(order_of(new_gallery)).to eq [['a3', 1], ['b1', 2], ['b2', 3], ['b3', 4]]
    end

    it 'keeps both galleries in order when several loaded photos move' do
      photos = old_gallery.photos.to_a
      [photos[0], photos[2]].each { |photo| photo.update!(gallery: new_gallery) }

      expect(order_of(new_gallery)).to eq [['b1', 1], ['b2', 2], ['b3', 3], ['a1', 4], ['a3', 5]]
      expect(order_of(old_gallery)).to eq [['a2', 1], ['a4', 2], ['a5', 3]]
    end

    it 'handles a photo that has no position' do
      photo('a2').update_columns(position: nil)
      photo('a2').update!(gallery: new_gallery)

      expect(order_of(new_gallery).last).to eq ['a2', 4]
    end
  end

  it 'keeps its place when only other fields change' do
    photo('a2').update!(caption: 'New caption', position: '2')

    expect(order_of(old_gallery)).to eq [['a1', 1], ['a2', 2], ['a3', 3], ['a4', 4], ['a5', 5]]
  end
end
