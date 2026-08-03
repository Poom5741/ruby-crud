# CommentsController handles public comment creation.
# Comments can only be created by authenticated users.
#
# TURBO STREAM RESPONSE:
# When a comment is created successfully, we respond with a Turbo Stream.
# Turbo Streams are a Rails 8 feature that lets the server send HTML fragments
# to update specific parts of the page WITHOUT a full page reload.
#
# HOW IT WORKS:
# 1. Comment form submits via fetch (Turbo intercepts the normal form submission)
# 2. Controller creates the comment and responds with Turbo Stream format
# 3. Turbo Stream response appends the new comment to the #comments div
# 4. No page reload! User sees the new comment instantly.
#
# This is NOT real-time (Action Cable/WebSockets). It's a standard HTTP response
# in Turbo Stream format. The magic is that Turbo intercepts the form submission.
class CommentsController < ApplicationController
  # authenticate_user! is provided by Devise.
  # If the user is not signed in, they're redirected to /users/sign_in.
  # This is a "before_action" — it runs BEFORE the action methods below.
  before_action :authenticate_user!

  # find_post runs before create to load the parent post.
  # We need @post to build the comment and to know where to redirect on failure.
  before_action :find_post

  # create: Build a new comment and save it to the database.
  # Called via POST /posts/:post_slug/comments
  def create
    # Build the comment under the parent post.
    # `build` is equivalent to `Comment.new(post: @post)`.
    # We merge current_user as the author — users can't spoof authorship.
    @comment = @post.comments.build(comment_params.merge(user: current_user))

    if @comment.save
      respond_to_saved_comment
    else
      # On failure: redirect back with error message.
      # We can't use `render :new` here because the comment form is on the post show page.
      redirect_to post_path(@post.slug), alert: @comment.errors.full_messages.join(', ')
    end
  end

  private

  # Respond after a comment is successfully saved.
  # Extracted from `create` to reduce its ABC complexity score.
  # Turbo Stream format renders create.turbo_stream.erb (appends comment without reload).
  def respond_to_saved_comment
    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to post_path(@post.slug), notice: 'Comment added.' }
    end
  end

  # Strong parameters — whitelist allowed comment attributes.
  # Mass assignment protection: without this, a malicious user could set
  # any attribute via the form (e.g., user_id: admin_user.id).
  def comment_params
    params.expect(comment: [:body])
  end

  def find_post
    # Load the parent post — public users can only comment on published posts.
    @post = Post.published.find_by!(slug: params.expect(:post_slug))
  end
end
