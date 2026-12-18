# frozen_string_literal: true

# View-facing wrapper for one category in a header dropdown menu.
#
# The menu partials render the same category twice — once as a link in the
# left-hand list, once as a tab pane on the right — and both need the same
# derived ids, css classes, and rendered item list. Building them once here
# keeps the partials to plain interpolation and guarantees the two halves
# agree on their anchors.
class MenuEntry
  attr_reader :category, :content

  delegate :name, :link, to: :category

  def initialize(menu:, category:, content:, active: false)
    @menu = menu
    @category = category
    @content = content
    @active = active
  end

  # A category with no items of its own links straight out instead of
  # opening a tab pane.
  def tabbed?
    content.present?
  end

  def link_partial
    tabbed? ? "application/menu_tab_link" : "application/menu_plain_link"
  end

  def list_id
    "#{@menu}-#{parameterized_name}-list"
  end

  def pane_id
    "#{@menu}-#{parameterized_name}-items"
  end

  def pane_href
    "##{pane_id}"
  end

  def active?
    tabbed? && @active
  end

  def link_class
    "mt-0 p-2 ps-3 multiples#{" active" if active?}"
  end

  def pane_class
    "tab-pane fade#{" active show" if active?}"
  end

  private
    def parameterized_name
      name.parameterize
    end
end
