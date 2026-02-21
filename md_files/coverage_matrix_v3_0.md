# Yamada Coaching v3.0 Coverage Matrix (Stage A)

Last updated: 2026-02-19  
Scope: Deterministic Coverage Foundation (`T172-T178`)

## 1. Purpose

This matrix is the SSOT for deterministic verification traceability between:

- UI/UX spec (`md_files/uiux_specs/uiux_spec_v3_0.md`)
- Backend API contract (OpenAPI + route behavior)
- Frontend integration behavior (iOS `APIClient`)
- Test layers (contract/stateful/fullstack live/fault/migration)

## 2. Legend

- `C`: OpenAPI contract tests
- `S`: Stateful transition tests (Hypothesis state machine)
- `L`: iOS live integration tests (`APILiveIntegrationTests`)
- `F`: Fault profile tests (timeout/5xx/slow/retry storm)
- `M`: Migration compatibility tests

## 3. Coverage Matrix

| SSOT Area | Feature/Transition | Backend Operation(s) | Frontend Callsite | Deterministic Coverage |
|---|---|---|---|---|
| Auth | Initial authentication | `POST /auth/token` | `APIClient.authenticate` | `C,S,L` |
| Auth | Refresh rotation | `POST /auth/token/refresh` | (token refresh path) | `C,S` |
| Auth | Refresh revoke -> re-auth | `POST /auth/token/revoke` -> `POST /auth/token` | (internal + login flow) | `C,S` |
| Home | App open -> home state | `GET /state/home` | `APIClient.fetchHomeState` | `C,S,L,F` |
| Journey | Home -> journey page | `GET /state/page/{page_id}` (`journey`) | `APIClient.fetchJourneyPage` | `C,S,L,F` |
| Journey | Science library view | `GET /state/page/{page_id}` (`settings`, `view=science_library`) | `APIClient.fetchScienceLibrary` | `C,L` |
| Widget | Widget state fetch | `GET /state/widget` | Widget + home sync path | `C,S` |
| Chat | Send text message | `POST /chat/send` | `APIClient.sendChatMessage` | `C,S,L,F` |
| Chat | Voice privacy branch | `POST /chat/send` (`message_type=voice`) | voice input flow | `C,S` |
| Chat | Message history fetch | `GET /chat/history` | `APIClient.fetchChatHistory` | `C,S,L` |
| Events | Single event logging | `POST /events` | `APIClient.sendEvent` | `C,S,L` |
| Events | Batch event logging | `POST /events/batch` | `APIClient.sendEventBatch` | `C,S,L` |
| Todos | Read active todos | `GET /todos/active` | `APIClient.fetchActiveTodos` | `C,S,L` |
| Todos | Suggested/accepted/completed transitions | `POST /todos/{id}/action` | `APIClient.performTodoAction` | `C,S` |
| Memory | Read memory | `GET /memory` | `APIClient.fetchCoachMemory` | `C,S,L` |
| Memory | Create memory | `POST /memory` | `APIClient.addMemoryItem` | `C,S,L` |
| Memory | Edit memory | `PUT /memory/{item_id}` | `APIClient.editMemoryItem` | `C,S,L` |
| Memory | Delete memory | `DELETE /memory/{item_id}` | `APIClient.deleteMemoryItem` | `C,S,L` |
| Profile | Read profile | `GET /account/profile` | `APIClient.fetchProfile` | `C,S,L` |
| Profile | Update profile | `PUT /account/profile` | `APIClient.updateProfile` | `C,S,L` |
| Voice Settings | Read voice controls | `GET /account/voice-settings` | `APIClient.fetchVoiceSettings` | `C,S,L` |
| Voice Settings | Update voice controls | `PUT /account/voice-settings` | `APIClient.updateVoiceSettings` | `C,S,L` |
| Push | Register device token | `POST /push/register` | `APIClient.registerPushToken` | `C,S,L` |
| Push | Unregister device token | `POST /push/unregister` | notification management flow | `C,S` |
| Live Activity | Register activity token | `POST /live-activity/register` | `APIClient.registerLiveActivity` | `C,S,L` |
| Live Activity | Update activity state | `PATCH /live-activity/update` | `APIClient.updateLiveActivity` | `C,S,L` |
| Onboarding | Read onboarding progress | `GET /onboarding/status` | `APIClient.fetchOnboardingStatus` | `C,S,L` |
| Onboarding | Advance onboarding steps | `POST /onboarding/step` | `APIClient.completeOnboardingStep` | `C,S,L` |
| Nutrition | Confirm meal | `POST /nutrition/confirm` | `APIClient.confirmMeal` | `C,S,L` |
| Nutrition | Search food | `GET /nutrition/search` | meal log search flow | `C,S` |
| Feedback | Submit rating | `POST /feedback` | `APIClient.sendFeedback` | `C,S,L` |
| Account | Export data | `GET /account/export` | `APIClient.exportAccountData` | `C,S,L` |
| Account | Delete + cancel-delete | `DELETE /account`, `POST /account/cancel-delete` | `APIClient.deleteAccount` + settings flow | `C,S` |

## 4. Critical Transition Set (Stage A Gate)

Critical transitions for `>=95%` deterministic coverage:

1. `auth.token -> auth.refresh -> auth.revoke -> auth.token`
2. `home.fetch -> page.fetch(journey/settings)`
3. `chat.send(text) -> chat.history`
4. `voice_settings.update(disable) -> chat.send(voice) -> 403`
5. `voice_settings.update(enable) -> chat.send(voice) -> 200`
6. `todos.active -> todos.action(accept/complete/undo)`
7. `memory.create -> memory.edit -> memory.delete`
8. `profile.update -> profile.get`
9. `onboarding.status -> onboarding.step`
10. `push.register -> push.unregister`
11. `live_activity.register -> live_activity.update`
12. `events.single -> events.batch`
13. `nutrition.confirm -> feedback.submit`
14. `account.delete -> account.cancel-delete`

## 5. Artifact and Repro Requirements

Every failed deterministic run must preserve:

- backend log
- contract JUnit XML
- stateful JUnit XML
- iOS `.xcresult`
- seed metadata
- one-line repro command

## 6. Ownership

- Frontend runner/workflow: `yamada_coaching_app`
- Backend contract/stateful/migration/fault: `yamada_coaching_backend`
- Update policy: when endpoint, transition, or callsite changes, update this file in the same PR.
