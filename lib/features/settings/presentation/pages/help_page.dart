import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../../core/config/env_config.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Access theme data for consistent styling
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Guide'),
        elevation: 0,
      ),
      body: Markdown(
        data: _helpContent,
        selectable: true,
        styleSheet: MarkdownStyleSheet(
          h1: theme.textTheme.headlineMedium?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
          h2: theme.textTheme.titleLarge?.copyWith(
            color: colorScheme.secondary,
            fontWeight: FontWeight.w600,
            height: 2.0, // Add spacing above headers
          ),
          h3: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
          p: theme.textTheme.bodyLarge?.copyWith(
            height: 1.5,
            color: colorScheme.onSurface.withValues(alpha: 0.8),
          ),
          listBullet: theme.textTheme.bodyLarge?.copyWith(
            color: colorScheme.primary,
          ),
          strong: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
          blockSpacing: 16.0,
        ),
      ),
    );
  }

  static final String _helpContent = '''
# About ${EnvConfig.appName}

**${EnvConfig.appName}** is a smart clipboard manager designed to enhance your productivity. It keeps a history of your copied items, organizes them, and provides powerful tools to manage your clipboard content.

---

## 🤖 Kopit Assistant

Kopit Assistant automatically summarizes long text clips to help you understand them at a glance.

*   **Smart Summaries:** Summaries appear only for long paragraphs or articles.
*   **Privacy First:** Clips that look sensitive (one-time codes, card numbers, keys and tokens, password-like strings) are detected automatically and kept out of the Assistant. Detection is pattern-based, so not every secret can be recognised.

---

## ⌨️ Keyboard Extension

Access your clips anywhere using the custom keyboard extension.

### How to Enable
1.  Go to **System Settings** -> **General** -> **Keyboard**.
2.  Select **Keyboards** -> **Add New Keyboard**.
3.  Tap **${EnvConfig.appName}** (or Kopit).
4.  Allow "Full Access" if prompted (required to communicate with the main app).

### Key Features
*   **Instant Search:** Find clips specifically from the keyboard without opening the app.
*   **Privacy Masking:** Clips detected as sensitive are hidden with `••••` to prevent prying eyes in public spaces.
*   **One-Tap Paste:** Tap any item to insert it directly into the text field.

---

## 🔒 Data Privacy

Your privacy is our top priority.

*   **Local Storage:** Your clipboard history stays on your device, stored in a secure local database.
*   **Minimal Data Usage:** Network requests are made **only** for Assistant features (summaries and chat), and only with clips not detected as sensitive.
*   **No Cloud Sync:** Your personal clips are never stored on external servers permanently.
''';
}
