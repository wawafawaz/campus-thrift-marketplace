
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';

class ListingAiService {
  final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.5-flash-lite',
  );

  Future<Map<String, dynamic>> generateListing(File imageFile) async {
    try {
      final imageBytes = await imageFile.readAsBytes();

      if (imageBytes.isEmpty) {
        throw Exception('The selected image is empty.');
      }

      final extension = imageFile.path.toLowerCase();

      final mimeType = extension.endsWith('.png')
          ? 'image/png'
          : extension.endsWith('.webp')
          ? 'image/webp'
          : extension.endsWith('.gif')
          ? 'image/gif'
          : 'image/jpeg';

      const prompt = '''
You are an AI assistant for UniThrift, a university preloved marketplace.

Analyse the uploaded product photo and generate a useful listing suggestion.

Return ONLY one valid JSON object. Do not include markdown or explanations.

Use exactly these fields:
{
  "name": "Short and clear product name",
  "category": "Books, Electronics, Fashion, Sports, Furniture, Bikes, or Clothes",
  "condition": "New, Like New, Good, or Used",
  "description": "Honest and concise product description based only on visible details",
  "estimated_price": 0.00
}

Instructions:
- Identify the most likely product from the image.
- Do not invent brands, specifications or features that cannot be seen.
- Do not claim the product is new or working unless the image supports it.
- Choose the closest category from the provided options.
- Estimate a reasonable second-hand selling price in Malaysian Ringgit (RM).
- The price is only a rough suggestion based on visual information, not a verified market price.
- If the exact condition cannot be determined from the image, use Good as a tentative suggestion.
- Keep the description suitable for a student marketplace.
- Return estimated_price as a number, not a string.
''';

      final content = Content.multi([
        TextPart(prompt),
        InlineDataPart(mimeType, imageBytes),
      ]);

      final response = await _generateWithRetry(content);

      final responseText = response.text;

      if (responseText == null || responseText.trim().isEmpty) {
        throw Exception('Gemini returned an empty response.');
      }

      final start = responseText.indexOf('{');
      final end = responseText.lastIndexOf('}');

      if (start == -1 || end == -1 || end <= start) {
        throw Exception('Unable to read AI-generated listing details.');
      }

      final jsonText = responseText.substring(start, end + 1);
      final decoded = jsonDecode(jsonText);

      if (decoded is! Map) {
        throw Exception('Invalid AI response format.');
      }

      final result = Map<String, dynamic>.from(decoded);

      final requiredFields = [
        'name',
        'category',
        'condition',
        'description',
        'estimated_price',
      ];

      for (final field in requiredFields) {
        if (!result.containsKey(field)) {
          throw Exception('AI response is missing: $field');
        }
      }

      return result;
    } catch (e) {
      throw Exception('AI listing generation failed: $e');
    }
  }

  Future<GenerateContentResponse> _generateWithRetry(
      Content content,
      ) async {
    const maxAttempts = 3;

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        print('Gemini AI attempt $attempt of $maxAttempts');

        final response = await _model
            .generateContent([content])
            .timeout(const Duration(seconds: 90));

        print('Gemini AI response received.');

        return response;
      } catch (e) {
        print('Gemini AI error on attempt $attempt: $e');

        final errorMessage = e.toString().toUpperCase();

        final isTemporaryError =
            errorMessage.contains('500') ||
                errorMessage.contains('503') ||
                errorMessage.contains('429') ||
                errorMessage.contains('INTERNAL') ||
                errorMessage.contains('UNAVAILABLE') ||
                errorMessage.contains('RESOURCE_EXHAUSTED') ||
                errorMessage.contains('TIMEOUT') ||
                errorMessage.contains('DEADLINE');

        if (!isTemporaryError || attempt == maxAttempts) {
          rethrow;
        }

        final delaySeconds = attempt * 2;

        print('Retrying Gemini in $delaySeconds seconds...');

        await Future.delayed(Duration(seconds: delaySeconds));
      }
    }

    throw Exception('Gemini could not generate the listing.');
  }
}
