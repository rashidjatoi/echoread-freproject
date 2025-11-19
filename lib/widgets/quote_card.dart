import 'package:flutter/material.dart';
import 'package:echoread/models/achievement.dart';

class QuoteCard extends StatefulWidget {
  final List<Quote> quotes;

  const QuoteCard({
    super.key,
    required this.quotes,
  });

  @override
  State<QuoteCard> createState() => _QuoteCardState();
}

class _QuoteCardState extends State<QuoteCard> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (widget.quotes.isEmpty) return const SizedBox();
    
    return Container(
      height: 280,
      child: PageView.builder(
        controller: _pageController,
        itemCount: widget.quotes.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          final quote = widget.quotes[index];
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2C3E50),
                  const Color(0xFF34495E),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Author image or icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.1),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: quote.imageUrl?.isNotEmpty == true
                      ? ClipOval(
                          child: Image.network(
                            quote.imageUrl!,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.format_quote,
                                color: Colors.white.withValues(alpha: 0.7),
                                size: 40,
                              );
                            },
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  strokeWidth: 2,
                                ),
                              );
                            },
                          ),
                        )
                      : Icon(
                          Icons.format_quote,
                          color: Colors.white.withValues(alpha: 0.7),
                          size: 40,
                        ),
                ),
                
                // Quote text
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        quote.text,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                          height: 1.4,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Author name and indicators
                Column(
                  children: [
                    Text(
                      quote.author.toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        fontSize: 12,
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Page indicators and check mark
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Check mark
                        Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4CAF50),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                        
                        // Page indicators
                        Row(
                          children: List.generate(
                            widget.quotes.length,
                            (dotIndex) => Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: dotIndex == _currentIndex
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                          ),
                        ),
                        
                        // Swipe indicator
                        Icon(
                          Icons.swipe,
                          color: Colors.white.withValues(alpha: 0.5),
                          size: 20,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}