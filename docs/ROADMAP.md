# Roadmap and implementation notes

The app is a functional foundation, not a clinically validated medical product.

## Included in this build
- Firebase email/password sign-up, login, logout and password reset
- Firestore profile and user-owned records
- Create/list/delete migraine episodes
- Medication and reminder record management
- Dashboard summaries and severity chart
- AI chat UI connected to a secure callable Cloud Function
- Comfort mode (reduced visual motion)
- PDF summary export
- Emergency dialer shortcut (manual user action)

## Follow-up work before public release
1. Implement scheduled local notifications and request permissions separately for Android and Web.
2. Add edit flows, pagination, data export/deletion and stronger validation.
3. Add automated widget, unit and integration tests.
4. Add App Check, callable-function rate limiting, abuse monitoring and privacy policy.
5. Review health-data retention, consent, regional legal requirements and security rules.
6. Verify Android manifest permissions and production signing.
7. Conduct accessibility testing, including reduced motion and screen readers.
