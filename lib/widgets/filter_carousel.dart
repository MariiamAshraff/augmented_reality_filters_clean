import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:augmented_reality_filters/filters/filter_models.dart';
import 'package:augmented_reality_filters/providers/filter_provider.dart';

class FilterCarousel extends StatelessWidget {
  final List<FilterModel> filters;
  final Function(FilterModel) onSelected;

  const FilterCarousel(
      {super.key, required this.filters, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Consumer<FilterProvider>(
      builder: (context, provider, _) {
        return SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            itemCount: filters.length,
            itemBuilder: (context, index) {
              final filter = filters[index];
              final isActive = provider.activeFilter?.id == filter.id ||
                  (provider.activeFilter == null && filter.id == 'none');

              return GestureDetector(
                onTap: () => onSelected(filter),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 75,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    gradient: isActive
                        ? LinearGradient(
                            colors: [
                              Colors.purple.shade400,
                              Colors.blue.shade400
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isActive ? null : Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isActive ? Colors.white : Colors.white54,
                      width: isActive ? 3 : 2,
                    ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: Colors.purple.withOpacity(0.5),
                              blurRadius: 15,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (filter.assetPath.isEmpty)
                        Icon(
                          Icons.close,
                          size: 32,
                          color: isActive ? Colors.white : Colors.white70,
                        )
                      else
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            filter.assetPath,
                            width: 50,
                            height: 50,
                            fit: BoxFit.contain,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        filter.name,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isActive ? FontWeight.bold : FontWeight.normal,
                          color: isActive ? Colors.white : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
