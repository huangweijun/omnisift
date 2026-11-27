# App Store Privacy Update For Weekly Reviews

Before submitting the build containing `POST /api/ios/events`, update App Store Connect App Privacy:

- Data type: Usage Data -> Product Interaction.
- Purpose: Analytics.
- Linked to identity: No.
- Used for tracking: No.
- Do not declare User ID, Device ID, Advertising Data, Other Diagnostic Data, or user content for this event funnel.

The app creates a random installation UUID. It is not derived from IDFA, IDFV, hardware identifiers, an account, or card content. Events contain only event name, event UUID, time, app version, language, allowlisted source, and allowlisted numeric counts. Raw events are aggregated and deleted after 90 days.

Also configure a 7-day introductory free trial for both monthly and annual subscription products in App Store Connect before claiming trial availability in the submitted storefront.
