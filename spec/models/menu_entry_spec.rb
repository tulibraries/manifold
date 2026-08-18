# frozen_string_literal: true

require "rails_helper"

RSpec.describe MenuEntry do
  let(:category) { FactoryBot.create(:category, name: "Library Services") }

  def entry(content: "<ul><li>an item</li></ul>", index: 0)
    described_class.new(menu: "visit", category: category, content: content, index: index)
  end

  describe "ids and anchors" do
    it "parameterizes the category name consistently across the list and pane" do
      expect(entry.list_id).to eql "visit-library-services-list"
      expect(entry.pane_id).to eql "visit-library-services-items"
      expect(entry.pane_href).to eql "#visit-library-services-items"
    end
  end

  describe "#tabbed?" do
    it "is true when the category rendered some items" do
      expect(entry).to be_tabbed
    end

    it "is false when the category rendered nothing" do
      expect(entry(content: "")).not_to be_tabbed
    end
  end

  describe "#link_partial" do
    it "renders a tab link for a category with items" do
      expect(entry.link_partial).to eql "application/menu_tab_link"
    end

    it "renders a plain link for a category without items" do
      expect(entry(content: "").link_partial).to eql "application/menu_plain_link"
    end
  end

  describe "active state" do
    it "marks only the first entry active" do
      expect(entry(index: 0).link_class).to include " active"
      expect(entry(index: 0).pane_class).to eql "tab-pane fade active show"
      expect(entry(index: 1).link_class).not_to include " active"
      expect(entry(index: 1).pane_class).to eql "tab-pane fade"
    end
  end

  describe "#link" do
    it "delegates to the category's link" do
      expect(entry.link).to eql category.link
    end
  end
end
