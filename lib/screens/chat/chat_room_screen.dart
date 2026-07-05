
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/car_listing_model.dart';
import '../../models/message_model.dart';
import '../../providers/chat_providers.dart';
import '../../providers/listing_providers.dart';
import '../../services/cloudinary_service.dart';

import '../../widgets/media_viewer.dart';

class ChatRoomScreen extends ConsumerStatefulWidget {
  const ChatRoomScreen({
    super.key,
    required this.roomId,
    required this.currentUser,
    required this.listingId,
    required this.otherUserId,
  });

  final String roomId;
  final User currentUser;
  final String listingId;
  final String otherUserId;

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  static const String _dummyCardNumber = '4242424242424242';
  static const String _dummyExpiry = '12/34';
  static const String _dummyCvv = '123';
  static const String _dummyName = 'AUTONOVA TEST';

  final TextEditingController _messageController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;
  final Set<String> _finalizingOfferIds = <String>{};

  bool _isListingSold() {
    final listing = ref.read(listingByIdProvider(widget.listingId)).value;
    return listing?.status.toLowerCase() == 'sold';
  }

  Future<bool> _showNovaPayDialog() async {
    final nameController = TextEditingController();
    final cardController = TextEditingController();
    final expiryController = TextEditingController();
    final cvvController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF6C63FF), size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Text('NovaPay', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context, false),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Enter your card details to complete the purchase securely.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF9999AA)),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'NAME ON CARD',
                    labelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1),
                    hintText: 'AUTONOVA TEST',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: cardController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'CARD NUMBER',
                    labelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1),
                    hintText: '4242 4242 4242 4242',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: expiryController,
                        keyboardType: TextInputType.datetime,
                        decoration: const InputDecoration(
                          labelText: 'EXPIRY',
                          labelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1),
                          hintText: '12/34',
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: cvvController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'CVV',
                          labelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1),
                          hintText: '123',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () {
                      final isValid =
                          nameController.text.trim().toUpperCase() == _dummyName &&
                          cardController.text.trim().replaceAll(' ', '') == _dummyCardNumber &&
                          expiryController.text.trim() == _dummyExpiry &&
                          cvvController.text.trim() == _dummyCvv;
                      Navigator.pop(context, isValid);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: const Text('Pay with NovaPay', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return result ?? false;
  }

  void _showPaymentResultScreen(bool success) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (success ? const Color(0xFF00C97A) : const Color(0xFFFF4D6D)).withValues(alpha: 0.1),
                ),
                child: Icon(
                  success ? Icons.check_circle_rounded : Icons.error_rounded,
                  color: success ? const Color(0xFF00C97A) : const Color(0xFFFF4D6D),
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                success ? 'Payment Successful' : 'Payment Failed',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5),
              ),
              const SizedBox(height: 12),
              Text(
                success 
                  ? 'Your transaction has been completed successfully. The listing is now marked as SOLD.' 
                  : 'We couldn\'t process your payment. Please check your card details and try again.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF9999AA), fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: success ? const Color(0xFF00C97A) : const Color(0xFFFF4D6D),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text(success ? 'Great!' : 'Try Again', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () {
      ref.read(chatServiceProvider).markAsRead(widget.roomId, widget.currentUser.uid);
    });
  }

  Future<void> _finalizeOfferPayment(MessageModel message) async {
    if (message.offerStatus != 'accepted' || message.offerPrice == null || _isListingSold()) {
      return;
    }

    final paymentSucceeded = await _showNovaPayDialog();
    if (!paymentSucceeded) {
      await ref.read(chatServiceProvider).updateOfferPaymentStatus(
            roomId: widget.roomId,
            messageId: message.id,
            paymentStatus: 'failed',
          );
      if (mounted) {
        _showPaymentResultScreen(false);
      }
      return;
    }

    setState(() => _finalizingOfferIds.add(message.id));
    try {
      await ref.read(chatServiceProvider).markOfferPaymentProcessing(
            roomId: widget.roomId,
            messageId: message.id,
            paymentIntentId: 'dummy_${DateTime.now().millisecondsSinceEpoch}',
          );

      await Future<void>.delayed(const Duration(seconds: 2));

      await ref.read(chatServiceProvider).finalizeOfferPaymentAndMarkSold(
            roomId: widget.roomId,
            messageId: message.id,
        listingId: widget.listingId,
        sellerId: widget.otherUserId,
        buyerId: widget.currentUser.uid,
        paidAmount: message.offerPrice!,
          );

      if (mounted) {
        _showPaymentResultScreen(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Finalize offer failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _finalizingOfferIds.remove(message.id));
      }
    }
  }

  void _sendMessage({String type = 'text', String? imageUrl, String? videoUrl, double? offerPrice}) {
    if (_isListingSold()) return;

    final text = _messageController.text.trim();
    if (text.isEmpty && type == 'text') return;

    ref.read(chatServiceProvider).sendMessage(
          roomId: widget.roomId,
          senderId: widget.currentUser.uid,
          receiverId: widget.otherUserId,
          listingId: widget.listingId,
          text: type == 'text' ? text : (type == 'image' ? '[Image]' : (type == 'video' ? '[Video]' : '[Offer]')),
          type: type,
          imageUrl: imageUrl,
          videoUrl: videoUrl,
          offerPrice: offerPrice,
          offerStatus: type == 'offer' ? 'pending' : null,
        );
    _messageController.clear();
  }

  Future<void> _pickAttachment() async {
    if (_isListingSold()) return;

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery (Photo)'),
              onTap: () {
                Navigator.pop(context);
                _uploadMedia(ImageSource.gallery, isVideo: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.video_library),
              title: const Text('Gallery (Video)'),
              onTap: () {
                Navigator.pop(context);
                _uploadMedia(ImageSource.gallery, isVideo: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera (Photo)'),
              onTap: () {
                Navigator.pop(context);
                _uploadMedia(ImageSource.camera, isVideo: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Camera (Video)'),
              onTap: () {
                Navigator.pop(context);
                _uploadMedia(ImageSource.camera, isVideo: true);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadMedia(ImageSource source, {required bool isVideo}) async {
    final XFile? file = isVideo 
      ? await _picker.pickVideo(source: source) 
      : await _picker.pickImage(source: source);
    
    if (file == null) return;

    setState(() => _isUploading = true);
    try {
      final url = await ref.read(cloudinaryServiceProvider).uploadImage(file);
      _sendMessage(
        type: isVideo ? 'video' : 'image', 
        imageUrl: isVideo ? null : url,
        videoUrl: isVideo ? url : null,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to upload: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showOfferDialog() {
    if (_isListingSold()) return;

    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Make an Offer'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'Enter your price (INR)',
            prefixText: 'INR ',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final price = double.tryParse(controller.text);
              if (price != null) {
                _sendMessage(type: 'offer', offerPrice: price);
                Navigator.pop(context);
              }
            },
            child: const Text('Send Offer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(chatMessagesProvider(widget.roomId));
    final listingAsync = ref.watch(listingByIdProvider(widget.listingId));
    final isChatLocked = listingAsync.value?.status.toLowerCase() == 'sold';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Chat', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(color: Theme.of(context).dividerColor, height: 1)),
      ),
      body: Column(
        children: [
          // Listing Context Header
          listingAsync.when(
            data: (listing) => listing == null ? const SizedBox() : _ListingHeader(listing: listing),
            loading: () => const SizedBox(height: 10, child: LinearProgressIndicator()),
            error: (_, _) => const SizedBox(),
          ),

          Expanded(
            child: messagesAsync.when(
              data: (messages) {
                if (messages.isEmpty) {
                  return const Center(child: Text('Start a conversation!'));
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message.senderId == widget.currentUser.uid;
                    return _MessageBubble(
                      message: message,
                      isMe: isMe,
                      isFinalizingOffer: _finalizingOfferIds.contains(message.id),
                      isChatLocked: isChatLocked,
                      onUpdateOffer: (status) async {
                        if (isChatLocked) return;

                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text('${status[0].toUpperCase()}${status.substring(1)} Offer?'),
                            content: Text('Are you sure you want to $status this price offer?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(context, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: status == 'accepted' ? const Color(0xFF00C97A) : const Color(0xFFFF4D6D),
                                  foregroundColor: Colors.white,
                                ),
                                child: Text('Confirm ${status[0].toUpperCase()}${status.substring(1)}'),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          ref.read(chatServiceProvider).updateOfferStatus(
                                roomId: widget.roomId,
                                messageId: message.id,
                                status: status,
                                offerSenderId: message.senderId,
                              );
                        }
                      },
                      onFinalizeOffer: () => _finalizeOfferPayment(message),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(child: Text('Error: $error')),
            ),
          ),

          if (_isUploading) const LinearProgressIndicator(),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.06), blurRadius: 12, offset: const Offset(0, -2))],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isChatLocked)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFFCC80)),
                      ),
                      child: const Text(
                        'This listing is SOLD. Chat is locked.',
                        style: TextStyle(
                          color: Color(0xFF8A4B00),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF6C63FF)),
                        onPressed: isChatLocked ? null : _pickAttachment,
                      ),
                      IconButton(
                        icon: const Icon(Icons.sell_outlined, color: Color(0xFF00C97A)),
                        onPressed: isChatLocked ? null : _showOfferDialog,
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),
                          child: TextField(
                            controller: _messageController,
                            enabled: !isChatLocked,
                            style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                            decoration: InputDecoration(
                              hintText: 'Type a message...',
                              hintStyle: TextStyle(color: Theme.of(context).hintColor),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 10),
                            ),
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: isChatLocked ? null : _sendMessage,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isChatLocked
                                  ? [const Color(0xFFBDBDC7), const Color(0xFFBDBDC7)]
                                  : [const Color(0xFF8B80FF), const Color(0xFF6C63FF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingHeader extends StatelessWidget {
  final CarListingModel listing;
  const _ListingHeader({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: listing.images.isNotEmpty
                ? Image.network(listing.images.first, width: 44, height: 44, fit: BoxFit.cover)
                : Container(width: 44, height: 44, color: Theme.of(context).colorScheme.surface,
                    child: const Icon(Icons.directions_car_rounded, color: Color(0xFFCCCCDD), size: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${listing.make} ${listing.model}',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color, fontSize: 14)),
                const SizedBox(height: 2),
                ShaderMask(
                  shaderCallback: (b) => const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00BFFF)]).createShader(b),
                  child: Text('₹${listing.price.toStringAsFixed(0)}',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFFCCCCDD)),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final bool isFinalizingOffer;
  final bool isChatLocked;
  final Function(String) onUpdateOffer;
  final VoidCallback onFinalizeOffer;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.isFinalizingOffer,
    required this.isChatLocked,
    required this.onUpdateOffer,
    required this.onFinalizeOffer,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
              if (message.type == 'image' || message.type == 'video') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MediaViewer(
                      url: message.type == 'image' ? message.imageUrl! : message.videoUrl!,
                      type: message.type,
                    ),
                  ),
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
              decoration: BoxDecoration(
                color: isMe ? const Color(0xFF6C63FF) : Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16).copyWith(
                  bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
                  bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
                ),
                boxShadow: [BoxShadow(color: isMe ? const Color(0xFF6C63FF).withValues(alpha: 0.15) : Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.05), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: _buildContent(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${message.timestamp.hour}:${message.timestamp.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 10, color: Color(0xFFBBBBCC)),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.isRead ? Icons.done_all_rounded : Icons.done_rounded,
                    size: 14,
                    color: message.isRead ? const Color(0xFF6C63FF) : const Color(0xFFCCCCDD),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (message.type == 'image') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(message.imageUrl!, fit: BoxFit.cover),
          ),
          if (message.text != '[Image]') ...[
            const SizedBox(height: 4),
            Text(message.text, style: TextStyle(color: isMe ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color)),
          ],
        ],
      );
    }

    if (message.type == 'video') {
      final thumbnailUrl = CloudinaryService.getVideoThumbnail(message.videoUrl ?? '');
      return Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: thumbnailUrl.isNotEmpty 
                  ? Image.network(
                      thumbnailUrl, 
                      height: 150, 
                      width: double.infinity, 
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 150,
                        color: Colors.black87,
                        child: const Icon(Icons.videocam, color: Colors.white24, size: 48),
                      ),
                    )
                  : Container(
                      height: 150,
                      color: Colors.black87,
                      child: const Icon(Icons.videocam, color: Colors.white24, size: 48),
                    ),
              ),
              const CircleAvatar(
                backgroundColor: Colors.white54,
                child: Icon(Icons.play_arrow, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            message.text == '[Video]' ? 'Video Message' : message.text,
            style: TextStyle(color: isMe ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color, fontSize: 12),
          ),
        ],
      );
    }

    if (message.type == 'offer') {
      final statusColor = message.offerStatus == 'accepted'
          ? const Color(0xFF00C97A)
          : (message.offerStatus == 'rejected' ? const Color(0xFFFF4D6D) : const Color(0xFFFFB547));

      return Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sell_rounded, size: 16, color: isMe ? Colors.white : const Color(0xFF6C63FF)),
              const SizedBox(width: 8),
              Text(
                'Price Offer',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isMe ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            ],
          ),
          Divider(color: isMe ? Colors.white24 : Theme.of(context).dividerColor),
          Text(
            '₹${message.offerPrice?.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isMe ? Colors.white : const Color(0xFF6C63FF),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: isMe ? 0.3 : 0.1),
              borderRadius: BorderRadius.circular(4),
              border: isMe ? Border.all(color: Colors.white, width: 0.5) : null,
            ),
            child: Text(
              message.offerStatus?.toUpperCase() ?? 'PENDING',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isMe ? Colors.white : statusColor,
              ),
            ),
          ),
          if (!isMe && message.offerStatus == 'pending' && !isChatLocked) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => onUpdateOffer('rejected'),
                  child: const Text('Decline', style: TextStyle(color: Color(0xFFFF4D6D))),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => onUpdateOffer('accepted'),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00C97A), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                  child: const Text('Accept'),
                ),
              ],
            ),
          ],
          if (isMe && message.offerStatus == 'accepted' && !isChatLocked) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isFinalizingOffer ? null : onFinalizeOffer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D9CDB),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                icon: isFinalizingOffer
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.lock_open_rounded, size: 16),
                label: Text(
                  message.offerPaymentStatus == 'paid'
                      ? 'Paid'
                      : (message.offerPaymentStatus == 'processing'
                          ? 'Payment Processing'
                          : (message.offerPaymentStatus == 'failed'
                              ? 'Retry Payment'
                              : 'Finalize Offer')),
                ),
              ),
            ),
          ],
          if (message.offerStatus == 'accepted' && message.offerPaymentStatus != null) ...[
            const SizedBox(height: 8),
            Text(
              'Payment: ${message.offerPaymentStatus!.replaceAll('_', ' ').toUpperCase()}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isMe ? Colors.white70 : const Color(0xFF667085),
              ),
            ),
          ],
        ],
      );
    }

    return Text(
      message.text,
      style: TextStyle(color: isMe ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color),
    );
  }
}
