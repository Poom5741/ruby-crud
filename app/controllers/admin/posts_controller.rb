# Admin::PostsController — full CRUD for posts plus publish/unpublish workflow.
#
# ADMIN vs PUBLIC PostsController:
# - Public PostsController (app/controllers/posts_controller.rb): read-only, published only
# - Admin::PostsController (this file): full CRUD, all statuses (draft + published)
# Both controllers manage the same Post model but with different access rules.
#
# STRONG PARAMETERS (post_params):
# Rails' mass assignment protection requires explicitly whitelisting parameters.
# Without strong params, a malicious user could POST `role: "admin"` and change their role.
# `permit` whitelists only the fields we want users to be able to set.
# `category_ids: []` allows an array of category IDs for the many-to-many relationship.
# `featured_image` allows a file upload via Active Storage.
#
# AUTHORIZE IN EACH ACTION:
# `authorize @post` in every action ensures Pundit checks permissions.
# The action name maps to the policy method: `create` action → `create?` method.
# This is more explicit than a blanket before_action, making it obvious which
# policy method is being checked for each action.
module Admin
  class PostsController < Admin::BaseController
    # Load the post before actions that operate on a specific record.
    # This avoids repeating `@post = Post.find(params[:id])` in every action.
    # `only:` is important — new/create don't have an :id, so we exclude them.
    before_action :set_post, only: %i[show edit update destroy publish unpublish]

    # index: List ALL posts (drafts + published) for admin management.
    # Public index only shows published; admin sees everything.
    def index
      # policy_scope applies PostPolicy::Scope — admins see all, readers see published.
      # Even though require_admin! prevents readers from reaching here,
      # using policy_scope is good practice: it's explicit and handles edge cases.
      @pagy, @posts = pagy(policy_scope(Post).includes(:user, :categories).order(created_at: :desc))
      authorize Post
    end

    # show: View a single post in admin (drafts are visible here, unlike public show).
    def show
      authorize @post
    end

    # new: Render the form for a new post.
    def new
      @post = Post.new
      authorize @post
      @categories = Category.order(:name)
    end

    # edit: Render the edit form for an existing post.
    def edit
      authorize @post
      @categories = Category.order(:name)
    end

    # create: Save a new post.
    def create
      @post = Post.new(post_params)
      # Associate the post with the currently logged-in admin.
      @post.user = current_user
      authorize @post

      if @post.save
        redirect_to admin_posts_path, notice: 'Post was successfully created.'
      else
        @categories = Category.order(:name)
        render :new, status: :unprocessable_content
      end
    end

    # update: Save changes to an existing post.
    def update
      authorize @post

      if @post.update(post_params)
        redirect_to admin_posts_path, notice: 'Post was successfully updated.'
      else
        @categories = Category.order(:name)
        render :edit, status: :unprocessable_content
      end
    end

    # destroy: Delete a post and all its comments (dependent: :destroy in Post model).
    def destroy
      authorize @post
      @post.destroy!
      redirect_to admin_posts_path, notice: 'Post was successfully deleted.', status: :see_other
    end

    # publish: Custom member action — set status to published and record the timestamp.
    # Route: PATCH /admin/posts/:id/publish
    #
    # WHY A SEPARATE PUBLISH ACTION vs just updating status?
    # 1. Semantic clarity — "publishing" is a meaningful business event, not just a field update
    # 2. We set published_at automatically, ensuring it's always accurate
    # 3. The admin doesn't need to know the published_at field exists
    # 4. Easy to add side effects later (e.g., send email notification to subscribers)
    def publish
      authorize @post
      @post.update!(status: :published, published_at: Time.current)
      redirect_to admin_posts_path, notice: "\"#{@post.title}\" is now published."
    end

    # unpublish: Custom member action — revert to draft status.
    # Route: PATCH /admin/posts/:id/unpublish
    def unpublish
      authorize @post
      @post.update!(status: :draft, published_at: nil)
      redirect_to admin_posts_path, notice: "\"#{@post.title}\" has been unpublished."
    end

    private

    # set_post: Loads a Post by its primary key (id).
    # In the admin, we look up by :id (not :slug like the public PostsController),
    # because admins work with all posts including drafts that might lack slugs.
    def set_post
      @post = Post.find(params.expect(:id))
    end

    # post_params: Strong parameters whitelist.
    #
    # STRONG PARAMETERS EXPLANATION:
    # `require(:post)` ensures the form submits data nested under "post" key.
    # `permit(...)` whitelists only safe fields.
    #
    # `category_ids: []` — array parameter for multi-select checkboxes.
    # When the form sends `post[category_ids][]`, Rails receives it as an array.
    # ActiveRecord's `has_many :through` association handles the join records automatically.
    #
    # `featured_image` — accepts an uploaded file (ActionDispatch::Http::UploadedFile).
    # Active Storage handles file storage; we just pass the file through strong params.
    def post_params
      params.expect(post: [:title, :body, :status, :featured_image, { category_ids: [] }])
    end
  end
end
