# CommentPolicy — controls who can create and moderate comments.
#
# ASYMMETRIC PERMISSIONS:
# Comments have different permissions per action, demonstrating Pundit's strength:
# - create?: Any authenticated user (readers AND admins can leave comments on public posts)
# - destroy?: Only admins (moderation — removing inappropriate comments)
#
# WHY NOT LET USERS DELETE THEIR OWN COMMENTS?
# For this educational blog, we keep it simple: only admins moderate.
# In a real app you'd check: `user.admin? || record.user == user`
# That's the power of policy objects — record.user gives access to the comment's author.
class CommentPolicy < ApplicationPolicy
  # index?: Admin can view all comments for moderation purposes.
  def index?
    user.admin?
  end

  # create?: Any authenticated user can comment on published posts.
  # `user.present?` is true for any signed-in user (admin or reader).
  # Unauthenticated users (user == nil) cannot comment.
  def create?
    user.present?
  end

  # destroy?: Only admins can delete comments (content moderation).
  # This prevents users from deleting each other's comments.
  # `user&.admin?` uses the safe navigation operator to handle nil user (unauthenticated).
  def destroy?
    user&.admin? == true
  end

  # Scope: admins see all comments for moderation.
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end
