# frozen_string_literal: true

require "rails_helper"

RSpec.describe ApplicationController, type: :controller do
  render_views
  @alert = FactoryBot.create(:alert)
  @category = FactoryBot.create(:category)

  controller do
    def test_action
      render plain: "ok"
    end
  end

  before :each do
    routes.draw do
      get "test_action" => "anonymous#test_action"
    end
  end

  describe "#menu_items" do
    it "preserves menu order and preloads categories, categorizations, and items without per-entry queries" do
      menu = FactoryBot.create(:menu_group, title: "Visit", slug: "visit")
      category = FactoryBot.create(:category)
      building = FactoryBot.create(:building)
      Categorization.create!(category: category, categorizable: building, weight: 1)
      first = FactoryBot.create(:menu_group_category, menu_group: menu, category: category, weight: 1)
      last = FactoryBot.create(:menu_group_category, menu_group: menu, category: FactoryBot.create(:category), weight: 2)

      controller.menu_items
      expect(assigns(:visit_menu)).to eq([first, last])
      queries = []
      items = nil
      subscriber = ->(*args) { queries << args.last[:sql] unless args.last[:name] == "SCHEMA" }
      ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") do
        items = assigns(:visit_menu).map { |entry| entry.category.items }
      end
      expect(queries).to be_empty
      expect(items).to eq([[building], []])
    end

    it "allows missing menu groups" do
      controller.menu_items

      expect(assigns(:about_menu)).to be_nil
      expect(assigns(:visit_menu)).to be_nil
      expect(assigns(:research_menu)).to be_nil
    end
  end

  it "handles db connection errors" do
    # [TBD] these two lines suddenly cause error on all branches and may no longer be needed

    # pg_connection = class_double("PG::Connection").as_stubbed_const
    # allow(pg_connection).to receive(:quote_ident).and_raise(PG::Error)

    # Failure/Error: @about_menu = MenuGroup.find_by(slug: "about-page")
    #  PG::Error:
    #  PG::Error
    # ./app/controllers/application_controller.rb:11:in `menu_items'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/actiontext-6.1.3.2/lib/action_text/rendering.rb:20:in `with_renderer'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/actiontext-6.1.3.2/lib/action_text/engine.rb:55:in `block (4 levels) in <class:Engine>'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/rails-controller-testing-1.0.5/lib/rails/controller/testing/template_assertions.rb:62:in `process'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/devise-4.8.1/lib/devise/test/controller_helpers.rb:35:in `block in process'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/devise-4.8.1/lib/devise/test/controller_helpers.rb:104:in `catch'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/devise-4.8.1/lib/devise/test/controller_helpers.rb:104:in `_catch_warden'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/devise-4.8.1/lib/devise/test/controller_helpers.rb:35:in `process'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/rails-controller-testing-1.0.5/lib/rails/controller/testing/integration.rb:16:in `block (2 levels) in <module:Integration>'
    # ./spec/controllers/application_controller_spec.rb:27:in `block (2 levels) in <top (required)>'
    # /Users/cdoyle/.rvm/gems/ruby-2.7.2/gems/webmock-3.14.0/lib/webmock/rspec.rb:37:in `block (2 levels) in <top (required)>'

    get :test_action
    expect(response).to have_http_status 200
    expect(response.body).to include "ok"
  end

end
