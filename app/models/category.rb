# frozen_string_literal: true

class Category < ApplicationRecord
  include Accountable
  include Draftable
  include Imageable
  extend FriendlyId
  friendly_id :name, use: [:slugged, :finders]
  friendly_id :slug_candidates, use: :slugged

  has_many :categorizations, dependent: :destroy
  accepts_nested_attributes_for :categorizations

  has_many :nested_categorizations, as: :categorizable, dependent: :destroy, class_name: "Categorization"
  has_many :categories, through: :nested_categorizations

  has_many :menu_group_categories, dependent: :destroy

  belongs_to :external_link, optional: true

  has_rich_text :long_description
  has_rich_text :draft_long_description
  has_rich_text :get_help
  has_rich_text :covid_alert

  validates :name, presence: true

  def slug_candidates
    [
      :name,
      [:name, :id]
    ]
  end

  # Because many types of Models can be categorized into a
  # single category, we need a way to return a single list of those objects.
  # Rather than making a SQL call per item, we group them by type (Buildings, Events, etc)
  # and then send a single SQL request per type.
  # If the limit_to parameter is provided, it limits the response
  # to items of that Class
  # eg @category.items(limit_to: [:events]) would
  #
  # When the category was passed to Category.preload_items, the records come
  # from that preload and no query runs.
  def items(limit_to: [], exclude: [])
    selected = categorizations.select do |categorization|
      type = categorization.categorizable_type.underscore.to_sym
      (limit_to.blank? || limit_to.include?(type)) && exclude.exclude?(type)
    end
    records = preloaded_categorizables || self.class.load_categorizables(selected)

    selected.filter_map { |categorization|
      record = records[[categorization.categorizable_type, categorization.categorizable_id]]
      next unless record

      # A record can belong to several categories with a different weight in
      # each, so every category gets its own copy to carry its weight.
      record.clone.tap { |item| item.category_weight = categorization.weight }
    }.sort_by { |categorized| [categorized.category_weight, categorized.label] }
  end

  # Loads the items of all the given categories with one query per categorized
  # type across all of them, instead of one query per type for each category.
  # The header menu uses this to load every menu category's items at once.
  def self.preload_items(categories)
    categories = categories.compact.uniq
    records = load_categorizables(categories.flat_map(&:categorizations))
    categories.each { |category| category.preloaded_categorizables = records }
  end

  # Returns { [type, id] => record } for the given categorizations, with one
  # query per categorizable type.
  def self.load_categorizables(categorizations)
    categorizations.group_by(&:categorizable_type).each_with_object({}) do |(type, group), records|
      type.constantize.where(id: group.map(&:categorizable_id)).find_each do |record|
        records[[type, record.id]] = record
      end
    rescue NameError => e
      # Skip types that no longer exist (like FindingAid)
      Rails.logger.warn "Skipping categorizable_type '#{type}' - constant not found: #{e.message}"
    end
  end

  attr_writer :preloaded_categorizables

  def reload(*)
    self.preloaded_categorizables = nil
    super
  end

  def link
    custom_url.presence || self
  end

  def label
    name
  end

  private
    attr_reader :preloaded_categorizables
end
