from django.urls import path

from assistant.views import AssistantChatView, AssistantConfirmActionView, AssistantStatusView

urlpatterns = [
    path("assistant/chat/", AssistantChatView.as_view(), name="assistant-chat"),
    path("assistant/actions/confirm/", AssistantConfirmActionView.as_view(), name="assistant-action-confirm"),
    path("assistant/status/", AssistantStatusView.as_view(), name="assistant-status"),
]
