# frozen_string_literal: true

require "rails_helper"

RSpec.describe MenuEntry do
  let(:category) { FactoryBot.create(:category, name: "Library Services") }

  def entry(content: "<ul><li>an item</li></ul>", active: true)
    described_class.new(menu: "visit", category: category, content: content, active: active)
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
    it "marks the selected tab active" do
      expect(entry(active: true).link_class).to include " active"
      expect(entry(active: true).pane_class).to eql "tab-pane fade active show"
      expect(entry(active: false).link_class).not_to include " active"
      expect(entry(active: false).pane_class).to eql "tab-pane fade"
    end

    it "never marks a plain link active" do
      expect(entry(content: "", active: true)).not_to be_active
    end
  end

  describe "#link" do
    it "delegates to the category's link" do
      expect(entry.link).to eql category.link
    end
  end
end
