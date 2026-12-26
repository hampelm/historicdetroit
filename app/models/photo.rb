# == Schema Information
#
# Table name: photos
#
#  id         :integer          not null, primary key
#  title      :string
#  caption    :text
#  byline     :string
#  gallery_id :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  position   :integer
#  photo      :string
#

class Photo < ApplicationRecord
  mount_uploader :photo, ImageUploader

  belongs_to :gallery, optional: true

  # Must be declared before acts_as_list, whose own before_update callback
  # places the photo in its new gallery.
  before_update :prepare_position_for_move, if: :will_save_change_to_gallery_id?
  acts_as_list scope: :gallery

  # Save image dimensions after upload
  after_save :store_dimensions, if: :saved_change_to_photo?

  # Calculate aspect ratio for justified gallery layout
  def aspect_ratio
    return 1.0 unless image_width.present? && image_height.present? && image_height > 0
    image_width.to_f / image_height.to_f
  end

  private

  # A photo that changes gallery goes to the end of the new one, unless its
  # position was changed too. The admin forms always submit the old position, so
  # acts_as_list would otherwise treat that as the position to use.
  def prepare_position_for_move
    requested_position = position if will_save_change_to_position?

    # Moving several photos at once shifts the ones left behind, so the position
    # loaded with this photo may be out of date.
    self.position = self.class.where(id: id).pick(:position)
    clear_attribute_changes([:position])

    self.position = requested_position
  end

  def store_dimensions
    return unless photo.present? && photo.file.present?

    begin
      img = MiniMagick::Image.open(photo.path)
      update_columns(image_width: img.width, image_height: img.height)
    rescue => e
      Rails.logger.warn "Could not read image dimensions for Photo #{id}: #{e.message}"
    end
  end
end
