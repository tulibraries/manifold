# frozen_string_literal: true

require "rails_helper"

RSpec.describe "application/_menu-items.html.erb", type: :view do
  let(:menu_group) { FactoryBot.create(:menu_group) }
  let(:custom_category) { FactoryBot.create(:category, custom_url: "https://example.com/custom") }
  let(:tabbed_category) { FactoryBot.create(:category, name: "Library Services") }
  let(:custom_item) { FactoryBot.create(:menu_group_category, menu_group:, category: custom_category, weight: 1) }
  let(:tabbed_item) { FactoryBot.create(:menu_group_category, menu_group:, category: tabbed_category, weight: 2) }

  before do
    allow(view).to receive(:get_items) do |category|
      if category == custom_category
        ""
      elsif category == tabbed_category
        "<ul><li><a href=\"/library-hours\">Library Hours</a></li></ul>"
      else
        ""
      end
    end
  end

  it "links directly to the category custom URL when no items are available" do
    render partial: "application/menu-items", locals: { menu: "visit", items: [custom_item] }

    expect(rendered).to include(%(href="#{custom_category.custom_url}"))
    expect(rendered).not_to include(%(href="#visit-#{custom_category.name.parameterize}-items"))
  end

  it "renders a tabbed panel when category has items" do
    render partial: "application/menu-items", locals: { menu: "visit", items: [tabbed_item] }

    anchor = "#visit-#{tabbed_category.name.parameterize}-items"
    expect(rendered).to include(%(href="#{anchor}"))
    expect(rendered).to include("<ul><li><a href=\"/library-hours\">Library Hours</a></li></ul>")
  end

  it "handles categories with and without items together" do
    render partial: "application/menu-items", locals: { menu: "visit", items: [custom_item, tabbed_item] }

    expect(rendered).to include(%(href="#{custom_category.custom_url}"))
    expect(rendered).to include(%(href="#visit-#{tabbed_category.name.parameterize}-items"))
  end

  it "calls get_items once per menu entry" do
    calls = []
    allow(view).to receive(:get_items) do |category|
      calls << category
      category == tabbed_category ? "<ul><li>Library Hours</li></ul>" : ""
    end

    render partial: "application/menu-items", locals: { menu: "visit", items: [custom_item, tabbed_item] }

    expect(calls).to contain_exactly(custom_category, tabbed_category)
  end

  it "activates the first populated tab after a direct link and connects its accessible labels" do
    allow(view).to receive(:get_items).and_call_original
    page = FactoryBot.create(:webpage, title: "Library Hours", categories: [tabbed_category])

    render partial: "application/menu-items", locals: { menu: "visit", items: [custom_item, tabbed_item] }

    html = Nokogiri::HTML.fragment(rendered)
    tab = html.at_css('[role="tab"]')
    panel = html.at_css('[role="tabpanel"]')
    expect(html.css('[role="tabpanel"]').length).to eq(1)
    expect(tab["class"].split).to include("active")
    expect(tab["aria-selected"]).to eq("true")
    expect(tab["aria-controls"]).to eq(panel["id"])
    expect(panel["aria-labelledby"]).to eq(tab["id"])
    expect(panel["class"].split).to include("active", "show")
    expect(panel.text).to include(page.label)
  end

  it "selects only one tab when multiple categories contain items" do
    another_category = FactoryBot.create(:category, name: "Another Category")
    another_item = FactoryBot.create(:menu_group_category, menu_group:, category: another_category)
    allow(view).to receive(:get_items).with(another_category).and_return("<ul><li>Another item</li></ul>")

    render partial: "application/menu-items", locals: { menu: "visit", items: [tabbed_item, another_item] }

    html = Nokogiri::HTML.fragment(rendered)
    expect(html.css('[role="tab"].active').length).to eq(1)
    expect(html.css('[role="tab"][aria-selected="false"]').length).to eq(1)
    expect(html.css('[role="tabpanel"].active').length).to eq(1)
  end

  it "does not render an empty panel for a direct link" do
    render partial: "application/menu-items", locals: { menu: "visit", items: [custom_item] }

    expect(Nokogiri::HTML.fragment(rendered).css('[role="tabpanel"]')).to be_empty
  end

  it "uses distinct container IDs for different menus" do
    visit_menu = render partial: "application/menu-items", locals: { menu: "visit", items: [tabbed_item] }
    visit_ids = Nokogiri::HTML.fragment(visit_menu).css("[id]").map { |node| node["id"] }
    about_menu = render partial: "application/menu-items", locals: { menu: "about", items: [tabbed_item] }
    about_ids = Nokogiri::HTML.fragment(about_menu).css("[id]").map { |node| node["id"] }

    expect(visit_ids & about_ids).to be_empty
  end
end
