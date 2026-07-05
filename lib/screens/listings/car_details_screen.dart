import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/car_listing_model.dart';
import '../../models/user_model.dart';
import '../../providers/chat_providers.dart';
import '../../providers/listing_providers.dart';
import '../../providers/auth_providers.dart';
import '../chat/chat_room_screen.dart';
import '../../widgets/review_dialog.dart';

class CarDetailsScreen extends ConsumerStatefulWidget {
  const CarDetailsScreen({super.key, required this.listing});

  final CarListingModel listing;

  @override
  ConsumerState<CarDetailsScreen> createState() => _CarDetailsScreenState();
}

class _CarDetailsScreenState extends ConsumerState<CarDetailsScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  String _heroTag(int index) => 'listing_${widget.listing.id}_image_$index';

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openPreview(int startIndex) {
    final images = widget.listing.images;
    final pageController = PageController(initialPage: startIndex);
    var currentIndex = startIndex;

    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            insetPadding: const EdgeInsets.all(16),
            backgroundColor: Colors.black,
            child: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: PageView.builder(
                        controller: pageController,
                        onPageChanged: (index) {
                          setDialogState(() => currentIndex = index);
                        },
                        itemCount: images.length,
                        itemBuilder: (context, index) {
                          final imageUrl = images[index];
                          return InteractiveViewer(
                            child: Hero(
                              tag: _heroTag(index),
                              child: Image.network(
                                imageUrl,
                                fit: BoxFit.contain,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) {
                                    return child;
                                  }
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                },
                                errorBuilder: (context, error, _) {
                                  return const Center(
                                    child: Icon(Icons.broken_image, size: 48),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(images.length, (index) {
                        final isActive = index == currentIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 6,
                          width: isActive ? 18 : 6,
                          decoration: BoxDecoration(
                            color: isActive ? Colors.white : Colors.white54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() => pageController.dispose());
  }

  Future<void> _showReviewDialog() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to rate.')),
      );
      return;
    }

    if (currentUser.uid == widget.listing.sellerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot rate yourself.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => ReviewDialog(revieweeId: widget.listing.sellerId),
    );
  }

  Future<void> _startChat() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to chat.')),
      );
      return;
    }

    if (currentUser.uid == widget.listing.sellerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot chat with yourself.')),
      );
      return;
    }

    final roomId = await ref.read(chatServiceProvider).getOrCreateChatRoom(
      listingId: widget.listing.id,
      buyerId: currentUser.uid,
      sellerId: widget.listing.sellerId,
    );

    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          roomId: roomId,
          currentUser: currentUser,
          listingId: widget.listing.id,
          otherUserId: widget.listing.sellerId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final isSold = listing.status.toLowerCase() == 'sold';
    final title = '${listing.make} ${listing.model}';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (FirebaseAuth.instance.currentUser != null)
            Consumer(
              builder: (context, ref, child) {
                final user = FirebaseAuth.instance.currentUser!;
                final userDataAsync = ref.watch(userByIdProvider(user.uid));
                
                return userDataAsync.when(
                  data: (userData) {
                    final isFavorite = userData?.favorites.contains(listing.id) ?? false;
                    return IconButton(
                      icon: Icon(
                        isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: isFavorite ? const Color(0xFFFF4D6D) : Theme.of(context).textTheme.titleMedium?.color,
                      ),
                      onPressed: () {
                        ref.read(listingServiceProvider).setFavorite(
                          userId: user.uid,
                          listingId: listing.id,
                          isFavorite: !isFavorite,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isFavorite ? 'Removed from saved cars' : 'Added to saved cars'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.only(right: 16.0),
                    child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                  ),
                  error: (_, _) => const SizedBox(),
                );
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (listing.images.isNotEmpty) ...[
            SizedBox(
              height: 240,
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemCount: listing.images.length,
                itemBuilder: (context, index) {
                  final imageUrl = listing.images[index];
                  return GestureDetector(
                    onTap: () => _openPreview(index),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Hero(
                        tag: _heroTag(index),
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) {
                              return child;
                            }
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          },
                          errorBuilder: (context, error, _) {
                            return const Center(
                              child: Icon(Icons.broken_image, size: 48),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(listing.images.length, (index) {
                final isActive = index == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: isActive ? 20 : 8,
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFF6C63FF) : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            const Text('Tap image to preview', textAlign: TextAlign.center),
            const SizedBox(height: 20),
          ],
          Text(title, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Theme.of(context).textTheme.titleMedium?.color)),
          if (isSold) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF4D6D).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFFF4D6D).withValues(alpha: 0.4)),
                ),
                child: const Text(
                  'SOLD',
                  style: TextStyle(
                    color: Color(0xFFFF4D6D),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          ShaderMask(
            shaderCallback: (b) => const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00BFFF)]).createShader(b),
            child: Text('₹${listing.price.toStringAsFixed(0)}',
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Theme.of(context).dividerColor),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.04), blurRadius: 10, offset: const Offset(0, 2))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Car Specs',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color),
                ),
                const SizedBox(height: 10),
                _SpecRow(label: 'Make', value: listing.make),
                _SpecRow(label: 'Model', value: listing.model),
                _SpecRow(label: 'Year', value: listing.year.toString()),
                _SpecRow(label: 'Mileage', value: '${listing.mileage} km'),
                _SpecRow(label: 'VIN', value: listing.vin?.isNotEmpty == true ? listing.vin! : 'Not provided'),
                _SpecRow(label: 'Status', value: listing.status),
                _SpecRow(
                  label: 'Premium',
                  value: listing.isPremium ? 'Yes' : 'No',
                ),
                _SpecRow(
                  label: 'Listed On',
                  value:
                      '${listing.createdAt.day.toString().padLeft(2, '0')}/${listing.createdAt.month.toString().padLeft(2, '0')}/${listing.createdAt.year}',
                ),
                if (listing.vinDetails.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Decoded VIN details',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: listing.vinDetails.entries
                        .map(
                          (entry) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6C63FF).withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFF6C63FF).withValues(alpha: 0.18)),
                            ),
                            child: Text(
                              '${entry.key}: ${entry.value}',
                              style: const TextStyle(
                                color: Color(0xFF6C63FF),
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SellerRatingSection(
            sellerId: listing.sellerId,
            onRatePressed: _showReviewDialog,
          ),
          const SizedBox(height: 24),
          Text('Description', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color)),
          const SizedBox(height: 12),
          Text(listing.description, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, height: 1.5)),
          const SizedBox(height: 20),
          // Location removed as per user request
          Text('Features', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color)),
          const SizedBox(height: 12),
          if (listing.features.isEmpty) Text('No features listed.', style: TextStyle(color: Theme.of(context).hintColor)),
          if (listing.features.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: listing.features
                  .map((feature) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00BFFF).withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF00BFFF).withValues(alpha: 0.2)),
                        ),
                        child: Text(feature, style: const TextStyle(color: Color(0xFF00BFFF), fontWeight: FontWeight.w600, fontSize: 13)),
                      ))
                  .toList(),
            ),
          const SizedBox(height: 24),
          Text('Location', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 200,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(listing.locationLat, listing.locationLng),
                  initialZoom: 13.0,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none, // Static map for details
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.autonova',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(listing.locationLat, listing.locationLng),
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_on,
                          color: Color(0xFFFF4D6D),
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Approximate location. Contact seller for exact details.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 40),
          const SizedBox(height: 24),
          _QASection(listing: listing),
          const SizedBox(height: 40),
          ElevatedButton.icon(
            onPressed: isSold ? null : _startChat,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              backgroundColor: isSold ? const Color(0xFFBDBDC7) : const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: Text(
              isSold ? 'Listing Sold' : 'Chat with Seller',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _QASection extends ConsumerStatefulWidget {
  final CarListingModel listing;
  const _QASection({required this.listing});

  @override
  ConsumerState<_QASection> createState() => _QASectionState();
}

class _QASectionState extends ConsumerState<_QASection> {
  final TextEditingController _questionController = TextEditingController();

  void _askQuestion() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please login to ask questions')));
      return;
    }

    if (_questionController.text.trim().isEmpty) return;

    await ref.read(listingServiceProvider).askQuestion(
      listingId: widget.listing.id,
      sellerId: widget.listing.sellerId,
      userId: user.uid,
      userName: user.displayName ?? 'Anonymous',
      questionText: _questionController.text.trim(),
    );

    _questionController.clear();
    if (mounted) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final questionsAsync = ref.watch(questionsProvider(widget.listing.id));
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isOwner = currentUserId == widget.listing.sellerId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Questions & Answers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color)),
        const SizedBox(height: 12),
        
        if (!isOwner) ...[
          TextField(
            controller: _questionController,
            decoration: InputDecoration(
              hintText: 'Ask a question about this car...',
              hintStyle: TextStyle(color: Theme.of(context).hintColor),
              suffixIcon: IconButton(onPressed: _askQuestion, icon: const Icon(Icons.send_rounded, color: Color(0xFF6C63FF))),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF6C63FF))),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              filled: true,
              fillColor: Theme.of(context).cardColor,
            ),
          ),
          const SizedBox(height: 16),
        ],

        questionsAsync.when(
          data: (questions) {
            if (questions.isEmpty) {
              return Text('No questions yet.', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13));
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: questions.length,
              separatorBuilder: (_, _) => const Divider(height: 24),
              itemBuilder: (context, index) {
                final q = questions[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.help_outline_rounded, size: 18, color: Color(0xFF6C63FF)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(q.questionText, style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodyLarge?.color))),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('By ${q.userName} • ${q.timestamp.day}/${q.timestamp.month}/${q.timestamp.year}', style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
                    
                    if (q.answerText != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFF00C97A).withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF00C97A).withValues(alpha: 0.2))),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.reply_rounded, size: 18, color: Color(0xFF00C97A)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(q.answerText!, style: TextStyle(fontStyle: FontStyle.italic, color: Theme.of(context).textTheme.bodyMedium?.color))),
                          ],
                        ),
                      ),
                    ] else if (isOwner) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => _showAnswerDialog(context, q),
                        icon: const Icon(Icons.add_comment_rounded, size: 16),
                        label: const Text('Reply to question'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF6C63FF),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Text('Error loading questions: $err'),
        ),
      ],
    );
  }

  void _showAnswerDialog(BuildContext context, dynamic question) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Answer Question'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Type your answer here...',
            hintStyle: TextStyle(color: Theme.of(context).hintColor),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6C63FF))),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              await ref.read(listingServiceProvider).answerQuestion(
                listingId: widget.listing.id,
                questionId: question.id,
                answerText: controller.text.trim(),
                askerId: question.userId,
                carTitle: '${widget.listing.make} ${widget.listing.model}',
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Post Answer'),
          ),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: const TextStyle(color: Color(0xFF9999AA))),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodyLarge?.color),
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerRatingSection extends StatelessWidget {
  const _SellerRatingSection({
    required this.sellerId,
    required this.onRatePressed,
  });

  final String sellerId;
  final VoidCallback onRatePressed;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users').doc(sellerId).get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 64,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        final data = snapshot.data?.data();
        final seller = data == null ? null : UserModel.fromMap(data, sellerId);
        final sellerName = seller?.name.trim();
        final rating = seller?.rating ?? 0.0;
        final reviewCount = seller?.reviewCount ?? 0;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.04), blurRadius: 10, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seller Rating',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color),
              ),
              const SizedBox(height: 10),
              Text(sellerName?.isNotEmpty == true ? sellerName! : 'Seller'),
              const SizedBox(height: 6),
              Row(
                children: [
                  ...List.generate(5, (index) {
                    final isFilled = index < rating.round();
                    return Icon(
                      isFilled ? Icons.star : Icons.star_border,
                      size: 20,
                      color: const Color(0xFFFFB547),
                    );
                  }),
                  const SizedBox(width: 8),
                  Text(
                    '${rating.toStringAsFixed(1)}/5',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    reviewCount > 0 ? '($reviewCount reviews)' : '(No reviews yet)',
                    style: TextStyle(color: Theme.of(context).hintColor),
                  ),
                ],
              ),
              if (FirebaseAuth.instance.currentUser?.uid != sellerId) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: onRatePressed,
                  icon: const Icon(Icons.rate_review_rounded, size: 18),
                  label: const Text('Rate Seller', style: TextStyle(fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6C63FF),
                    side: const BorderSide(color: Color(0xFF6C63FF)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
