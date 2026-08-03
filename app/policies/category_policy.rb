# CategoryPolicy — controls access to Category records.
#
# Categories are purely admin-managed content (like tags for posts).
# All CRUD operations require admin role.
# Regular readers have no reason to create/edit/delete categories —
# they just see which categories posts belong to on the public blog.
class CategoryPolicy < ApplicationPolicy
  # All actions require admin — categories are managed exclusively in the admin panel.
  def index?
    user.admin?
  end

  def show?
    user.admin?
  end

  def create?
    user.admin?
  end

  def new?
    create?
  end

  def update?
    user.admin?
  end

  def edit?
    update?
  end

  def destroy?
    user.admin?
  end

  # Scope: admins see all categories.
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end
