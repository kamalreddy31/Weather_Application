import 'package:material_ui/material_ui.dart';

import '../models/weather_model.dart';

class CitySearchField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSearch;
  final ValueChanged<String> onChanged;
  final ValueChanged<CityLocationModel> onSuggestionSelected;
  final List<CityLocationModel> suggestions;
  final bool isSearching;
  final String? suggestionMessage;

  const CitySearchField({
    super.key,
    required this.controller,
    required this.onSearch,
    required this.onChanged,
    required this.onSuggestionSelected,
    required this.suggestions,
    required this.isSearching,
    required this.suggestionMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('city-search-field'),
                controller: controller,
                textInputAction: TextInputAction.search,
                onChanged: onChanged,
                onSubmitted: (_) => onSearch(),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search for a city',
                  hintStyle: const TextStyle(color: Color(0xFFB7C7DA)),
                  prefixIcon: const Icon(
                    Icons.location_city_rounded,
                    color: Color(0xFF9BE7FF),
                  ),
                  suffixIcon: isSearching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF9BE7FF),
                            ),
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0x20FFFFFF),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide(color: Color(0x30FFFFFF)),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide(color: Color(0xFF9BE7FF)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              key: const Key('city-search-button'),
              tooltip: 'Search city',
              onPressed: onSearch,
              icon: const Icon(Icons.search_rounded),
              style: IconButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: const Color(0x20FFFFFF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0x30FFFFFF)),
                ),
              ),
            ),
          ],
        ),
        if (suggestions.isNotEmpty || suggestionMessage != null) ...[
          const SizedBox(height: 8),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: Container(
              key: const Key('city-suggestion-panel'),
              decoration: BoxDecoration(
                color: const Color(0xFF102947),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x30FFFFFF)),
              ),
              child: suggestions.isNotEmpty
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final suggestion in suggestions)
                          _buildSuggestion(suggestion),
                      ],
                    )
                  : Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        suggestionMessage!,
                        key: const Key('city-suggestion-message'),
                        style: const TextStyle(
                          color: Color(0xFFCAD7E8),
                          fontSize: 13,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSuggestion(CityLocationModel location) {
    final regionAndCountry = [
      if (location.region != null && location.region!.isNotEmpty)
        location.region!,
      if (location.country != null && location.country!.isNotEmpty)
        location.country!,
    ].join(', ');

    return InkWell(
      key: ValueKey(
        'city-suggestion-${location.latitude}-${location.longitude}',
      ),
      borderRadius: BorderRadius.circular(14),
      onTap: () => onSuggestionSelected(location),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              color: Color(0xFF9BE7FF),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (regionAndCountry.isNotEmpty)
                    Text(
                      regionAndCountry,
                      style: const TextStyle(
                        color: Color(0xFFB7C7DA),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.north_west_rounded,
              color: Color(0xFFB7C7DA),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
