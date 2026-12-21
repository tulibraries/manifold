# frozen_string_literal: true

require "rails_helper"


RSpec.describe Category, type: :model do


  it_behaves_like "accountable"

  let(:category) { FactoryBot.create(:category) }
  let(:parent_category) { FactoryBot.create(:category_parent) }


  describe "A basic category" do
    context "has a name" do
      it "doesn't error when built" do
        expect { category }.not_to raise_error
      end

      it "has a name attribute" do
        expect(category).to respond_to(:name)
      end

      it "returns the expectd value for name" do
        expect(category.name).to eql("Dreaming")
      end
    end

    context "when it doesn't have a name" do
      let(:category) { FactoryBot.build(:category) }
      it "should raise a validation error" do
        category.name = nil
        expect { category.save! }.to raise_error(/Name can't be blank/)
      end
    end
  end

  describe "A category with an image" do
    let(:category) { FactoryBot.create(:category, :with_image) }

    it "responds to image" do
      expect(category).to respond_to(:image)
    end

    it "responds with blob" do
      expect(category.image).to be_a_kind_of(ActiveStorage::Attached::One)
    end
  end

  describe "A category with an description" do
    let(:category) { FactoryBot.create(:category, :with_description) }

    it "responds to description" do
      expect(category).to respond_to(:description)
    end

    it "matches description" do
      expect(category.description).to match("It's what the category is about")
    end

    context "when it doesn't have a description" do
      it "should not raise a validation error" do
        category.description = nil
        expect { category.save! }.to_not raise_error
      end
    end
  end

  describe "A category with a long description" do
    let(:category) { FactoryBot.create(:category, :with_long_description) }

    it "responds to long description" do
      expect(category).to respond_to(:long_description)
    end

    it "matches long description" do
      expect(category.long_description.body.to_plain_text).to match("It's more about what the category is about")
    end

    context "when it doesn't have a long description" do
      it "should not raise a validation error" do
        category.long_description = nil
        expect { category.save! }.to_not raise_error
      end
    end
  end

  describe "A category with a Get Help box" do
    let(:category) { FactoryBot.create(:category, :with_get_help) }

    it "responds to help text" do
      expect(category).to respond_to(:get_help)
    end

    it "matches help text" do
      expect(category.get_help.body.to_plain_text).to include("Helping Hands Help the World")
    end
  end

  describe "#url" do

    let(:category) { FactoryBot.create(:category) }

    context "with custom_url defined" do
      let(:category) { FactoryBot.create(:category, :custom_url) }

      it "returns the expected path" do
        expect(category.custom_url).to eq "http://sand.man"
      end
    end

    context "without a custom_url defined" do
      let(:policy) { FactoryBot.create(:policy) }
      let(:page) { FactoryBot.create(:webpage) }

      context "when items are in the category" do
        before do
          page.categories << category
          policy.categories << category
        end

        context "when an external link is in the category" do
          let(:external_link) { FactoryBot.create(:external_link) }
          before do
            external_link.categories << category
          end

          it "does not return the external_link as the url" do
            expect(url_for(category)).to_not eq url_for(external_link)
          end
        end
      end
    end

  end

  describe "#items" do
    let(:building) { FactoryBot.create(:building) }
    let(:building2) { FactoryBot.create(:building) }
    let(:event) { FactoryBot.create(:event) }

    context "no items categorized" do
      it "should return an array" do
        expect(category.items).to be_a_kind_of(Array)
      end

      it "should be an empty array" do
        expect(category.items).to eql []
      end
    end

    context "items of one type in this category" do
      before do
        building.categories << category
        building2.categories << category
      end
      it "should return an array" do
        expect(category.items).to be_a_kind_of(Array)
      end

      it "should include expected items" do
        expect(category.items).to include(building, building2)
      end
    end

    context "items of multiple types in this category" do
      before do
        building.categories << category
        event.categories << category
      end

      it "should include expected items" do
        expect(category.items).to include(building, event)
      end

      context "when limit_to parameter is passed with a Class name" do
        it "returns items of that type" do
          expect(category.items(limit_to: [:event])).to include(event)
        end

        it "does not return items of other types" do
          expect(category.items(limit_to: [:event])).to_not include(building)
        end
      end

      context "when exclude paramater is passed with a Class name" do
        it "does not include items of that type" do
          expect(category.items(exclude: [:event])).to_not include(event)
        end

        it "does include items of other types" do
          expect(category.items(exclude: [:event])).to include(building)
        end
      end
    end

    context "when items in a category are weighted" do
      before do
        building.categories << category
        building.categorizations.first.update("weight" => 3)
        building2.categories << category
        building2.categorizations.first.update("weight" => 1)
        event.categories << category
        event.categorizations.first.update("weight" => 2)
      end

      it "returns items in the expected order" do
        expect(category.items).to eql [building2, event, building]
      end
    end

    context "when some items in a category are weighted and some are not" do
      before do
        building.categories << category
        building.categorizations.first.update("weight" => 2)

        building2.categories << category

        event.categories << category
        event.categorizations.first.update("weight" => 1)
      end

      it "weighted items sort first, in expected order, followed by unweighted items" do
        expect(category.items).to eql [event, building, building2]
      end
    end

    context "when no items are weighted" do
      before do
        building.categories << category
        building2.categories << category
        event.categories << category
      end
      it "sorts them alphabetically by label" do
        expect(category.items).to eql [building, building2, event]
      end
    end

    context "deleting an categorized item" do
      before do
        building.categories << category
      end

      it "is no longer in the category items list" do
        old_building = building
        building.destroy
        expect(category.items).not_to include(old_building)
      end
    end

    context "when a categorization points at a record that no longer exists" do
      it "skips it" do
        building.categories << category
        building2.categories << category
        building2.delete # skips callbacks, so its categorization is left behind

        expect(category.reload.items).to eql [building]
      end
    end
  end

  describe ".preload_items" do
    let(:building) { FactoryBot.create(:building) }
    let(:building2) { FactoryBot.create(:building) }
    let(:event) { FactoryBot.create(:event) }
    let(:other_category) { FactoryBot.create(:category) }

    def categorize(record, into:, weight:)
      Categorization.create!(category: into, categorizable: record, weight: weight)
    end

    def sql_during
      queries = []
      subscriber = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" || payload[:cached] }
      ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") { yield }
      queries
    end

    before do
      categorize(building, into: category, weight: 2)
      categorize(event, into: category, weight: 1)
      categorize(building, into: other_category, weight: 1)
      categorize(building2, into: other_category, weight: 2)
    end

    it "loads the items with one query per type across all the categories" do
      categories = Category.where(id: [category.id, other_category.id]).includes(:categorizations).to_a

      queries = sql_during { Category.preload_items(categories) }

      expect(queries.size).to eq 2
    end

    it "returns the same items as an unpreloaded category, without querying" do
      categories = Category.where(id: [category.id, other_category.id]).includes(:categorizations).to_a
      Category.preload_items(categories)
      preloaded = categories.index_by(&:id)

      queries = sql_during do
        expect(preloaded[category.id].items).to eql [event, building]
        expect(preloaded[other_category.id].items).to eql [building, building2]
      end

      expect(queries).to be_empty
    end

    it "keeps each category's own weight for a record in both categories" do
      categories = Category.where(id: [category.id, other_category.id]).includes(:categorizations).to_a
      Category.preload_items(categories)
      preloaded = categories.index_by(&:id)

      expect(preloaded[category.id].items.find { |item| item == building }.category_weight).to eq 2
      expect(preloaded[other_category.id].items.find { |item| item == building }.category_weight).to eq 1
    end

    it "still applies limit_to and exclude" do
      Category.preload_items([category])

      expect(category.items(limit_to: [:event])).to eql [event]
      expect(category.items(exclude: [:event])).to eql [building]
    end

    it "is cleared by reload" do
      Category.preload_items([category])
      categorize(building2, into: category, weight: 3)

      expect(category.reload.items).to eql [event, building, building2]
    end
  end

  context "#categories" do

    it "is responded to" do
      expect(category).to respond_to(:categories)
    end

    it "allows a category to be added" do
      expect { parent_category.categories << category }.not_to raise_error
    end

    it "returns a collection of categories" do
      parent_category.categories << category
      expect(parent_category.categories).to include(category)
    end
  end

  #convenience method for specs that return paths to other models
  def url_for(instance)
    Rails.application.routes.url_helpers.url_for(instance)
  end
end
