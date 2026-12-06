import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/chat_message.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/attachment_validator.dart';
import '../../widgets/chat_bubble.dart';

class ChatScreen extends StatefulWidget {
  final AppUser otherUser;
  const ChatScreen({super.key, required this.otherUser});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _firestore = FirestoreService();
  final _recorder = AudioRecorder();
  late final String _myUid;
  late final String _chatId;
  bool _isRecording = false;
  bool _isSendingMedia = false;
  ChatMessage? _replyTo;
  bool _markingRead = false;
  bool _didInitialScroll = false;
  int _lastMessageCount = 0;
  final _recordSecondsController = StreamController<int>.broadcast();
  int _recordSeconds = 0;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    _myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
    _chatId = _firestore.chatIdFor(_myUid, widget.otherUser.uid);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _recorder.dispose();
    _recordTimer?.cancel();
    _recordSecondsController.close();
    super.dispose();
  }

  bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _showMessageOptions(BuildContext btnCtx, ChatMessage msg) {
    final isSender = msg.senderId == _myUid;
    final RenderBox button = btnCtx.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Navigator.of(btnCtx).overlay!.context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<String>(
      context: btnCtx,
      position: position,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 8,
      items: [
        const PopupMenuItem(value: 'reply', child: Row(children: [
          Icon(Icons.reply_rounded, color: AppColors.maroon, size: 20),
          SizedBox(width: 12), Text('Reply'),
        ])),
        if (isSender) ...[
          const PopupMenuItem(value: 'edit', child: Row(children: [
            Icon(Icons.edit_outlined, color: AppColors.maroon, size: 20),
            SizedBox(width: 12), Text('Edit message'),
          ])),
          const PopupMenuItem(value: 'delete_all', child: Row(children: [
            Icon(Icons.delete_forever_outlined, color: Colors.red, size: 20),
            SizedBox(width: 12),
            Text('Delete for everyone', style: TextStyle(color: Colors.red)),
          ])),
        ],
        if (!isSender)
          const PopupMenuItem(value: 'delete_me', child: Row(children: [
            Icon(Icons.delete_outline, color: Colors.red, size: 20),
            SizedBox(width: 12),
            Text('Delete for me', style: TextStyle(color: Colors.red)),
          ])),
      ],
    ).then((value) {
      if (!mounted) return;
      if (value == 'reply') {
        setState(() => _replyTo = msg);
      } else if (value == 'edit') {
        _editMessage(msg);
      } else if (value == 'delete_all') {
        _firestore.deleteMessage(_chatId, msg.id, forEveryone: true, myUid: _myUid);
      } else if (value == 'delete_me') {
        _firestore.deleteMessage(_chatId, msg.id, forEveryone: false, myUid: _myUid);
      }
    });
  }

  void _editMessage(ChatMessage msg) {
    final editController = TextEditingController(text: msg.text);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit message'),
        content: TextField(
          controller: editController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Edit your message...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final newText = editController.text.trim();
              if (newText.isNotEmpty && newText != msg.text) {
                try {
                  await _firestore.editMessage(_chatId, msg.id, newText);
                  if (mounted) Navigator.pop(context);
                } catch (e) {
                  if (mounted) {
                    Navigator.pop(context);
                    _snack('Failed to edit message. Please try again.');
                  }
                }
              } else {
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('Save', style: TextStyle(color: AppColors.pink)),
          ),
        ],
      ),
    );
  }

  void _showAttachmentMenu(BuildContext btnCtx) {
    final RenderBox button = btnCtx.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Navigator.of(btnCtx).overlay!.context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    showMenu<String>(
      context: btnCtx,
      position: position,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 8,
      items: [
        const PopupMenuItem(value: 'image', child: Row(children: [
          Icon(Icons.image_outlined, color: Colors.pinkAccent, size: 20),
          SizedBox(width: 12), Text('Image'),
        ])),
        const PopupMenuItem(value: 'doc', child: Row(children: [
          Icon(Icons.insert_drive_file_outlined, color: Colors.blueAccent, size: 20),
          SizedBox(width: 12), Text('Document'),
        ])),
      ],
    ).then((value) {
      if (!mounted) return;
      if (value == 'image') _pickImage();
      if (value == 'doc') _pickDoc();
    });
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final error = AttachmentValidator.validate(bytes.length, 'image');
    if (error != null) { _snack(error); return; }
    setState(() => _isSendingMedia = true);
    final url = await CloudinaryService.uploadImage(file);
    if (mounted) setState(() => _isSendingMedia = false);
    if (url == null || !mounted) return;
    await _firestore.sendMessage(myUid: _myUid, otherUid: widget.otherUser.uid, text: '', mediaUrl: url, mediaType: 'image');
    _scrollToBottom();
  }

  Future<void> _pickDoc() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv'],
      withData: true,
    );
    if (result == null) return;
    final f = result.files.single;
    final error = AttachmentValidator.validate(f.size, 'doc');
    if (error != null) { _snack(error); return; }
    setState(() => _isSendingMedia = true);
    String? url;
    if (f.bytes != null) {
      url = await CloudinaryService.uploadBytes(f.bytes!, f.name, 'raw');
    } else if (f.path != null) {
      url = await CloudinaryService.uploadFile(File(f.path!), 'raw');
    }
    if (mounted) setState(() => _isSendingMedia = false);
    if (url == null || !mounted) return;
    await _firestore.sendMessage(myUid: _myUid, otherUid: widget.otherUser.uid, text: '', mediaUrl: url, mediaType: 'doc');
    _scrollToBottom();
  }

  Future<void> _openRecorder() async {
    if (!await _recorder.hasPermission()) {
      if (mounted) _snack('Microphone permission denied');
      return;
    }
    const path = 'audio_recording.m4a';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1), path: path);
    _recordSeconds = 0;
    _recordSecondsController.add(0);
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _recordSeconds++;
      _recordSecondsController.add(_recordSeconds);
    });
    if (mounted) setState(() => _isRecording = true);
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    await _recorder.stop();
    if (mounted) setState(() => _isRecording = false);
  }

  Future<void> _sendRecording() async {
    _recordTimer?.cancel();
    final recordedPath = await _recorder.stop();
    if (mounted) setState(() { _isRecording = false; _isSendingMedia = true; });
    if (recordedPath == null || !mounted) {
      if (mounted) setState(() => _isSendingMedia = false);
      return;
    }
    String? url;
    if (recordedPath.startsWith('blob:')) {
      url = await CloudinaryService.uploadFromUrl(recordedPath, 'audio_${DateTime.now().millisecondsSinceEpoch}.m4a');
    } else {
      url = await CloudinaryService.uploadFile(File(recordedPath), 'video');
    }
    if (mounted) setState(() => _isSendingMedia = false);
    if (url == null || !mounted) return;
    await _firestore.sendMessage(
      myUid: _myUid,
      otherUid: widget.otherUser.uid,
      text: '',
      mediaUrl: url,
      mediaType: 'audio',
      replyToId: _replyTo?.id ?? '',
      replyToText: _replyTo?.text.isNotEmpty == true ? _replyTo!.text : (_replyTo?.mediaType ?? ''),
      replyToSender: _replyTo != null
          ? (_replyTo!.senderId == _myUid
              ? (context.read<AppAuthProvider>().profile?.fullName ?? 'You')
              : widget.otherUser.fullName)
          : '',
    );
    setState(() => _replyTo = null);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final reply = _replyTo;
    setState(() => _replyTo = null);
    _controller.clear();
    await _firestore.sendMessage(
      myUid: _myUid,
      otherUid: widget.otherUser.uid,
      text: text,
      replyToId: reply?.id ?? '',
      replyToText: reply?.text.isNotEmpty == true ? reply!.text : (reply?.mediaType ?? ''),
      replyToSender: reply != null
          ? (reply.senderId == _myUid
              ? (context.read<AppAuthProvider>().profile?.fullName ?? 'You')
              : widget.otherUser.fullName)
          : '',
    );
    _scrollToBottom();
  }

  // Shared no-hover style for all input bar icon buttons
  static final _noHoverStyle = ButtonStyle(
    overlayColor: WidgetStateProperty.all(Colors.transparent),
    splashFactory: NoSplash.splashFactory,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white24,
              backgroundImage: widget.otherUser.photoUrl.isNotEmpty
                  ? NetworkImage(widget.otherUser.photoUrl)
                  : null,
              child: widget.otherUser.photoUrl.isEmpty
                  ? Text(widget.otherUser.fullName.isNotEmpty ? widget.otherUser.fullName[0] : '?')
                  : null,
            ),
            const SizedBox(width: 12),
            Text(widget.otherUser.fullName.isNotEmpty ? widget.otherUser.fullName : widget.otherUser.username),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _firestore.watchMessages(_chatId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.pink));
                }
                final messages = (snapshot.data ?? [])
                    .where((m) => !m.deletedFor.contains(_myUid))
                    .toList();
                // Mark other person's unread messages as read (debounced)
                final hasUnread = messages.any(
                  (m) => m.senderId != _myUid && !m.read,
                );
                if (hasUnread && !_markingRead) {
                  _markingRead = true;
                  _firestore.markChatAsRead(_myUid, widget.otherUser.uid)
                      .whenComplete(() => _markingRead = false);
                }
                if (messages.isEmpty) {
                  return const Center(child: Text('Say hello 👋'));
                }
                // Only auto-scroll if user is near the bottom or a new message arrived
                final isNewMessage = _lastMessageCount > 0 && messages.length > _lastMessageCount;
                _lastMessageCount = messages.length;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!_scrollController.hasClients) return;
                  if (!_didInitialScroll || isNewMessage) {
                    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
                    _didInitialScroll = true;
                  }
                });
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final msg = messages[i];
                    final myProfile = context.read<AppAuthProvider>().profile;
                    final showDate = i == 0 || !_sameDay(messages[i - 1].sentAt, msg.sentAt);
                    return Column(
                      children: [
                        if (showDate) _DateSeparator(date: msg.sentAt),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ChatBubble(
                            message: msg,
                            isMe: msg.senderId == _myUid,
                            onOptions: (btnCtx) => _showMessageOptions(btnCtx, msg),
                            onReply: () => setState(() => _replyTo = msg),
                            senderPhotoUrl: msg.senderId == _myUid
                                ? (myProfile?.photoUrl ?? '')
                                : widget.otherUser.photoUrl,
                            senderName: msg.senderId == _myUid
                                ? (myProfile?.fullName ?? '')
                                : widget.otherUser.fullName,
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_replyTo != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.maroon.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: const Border(left: BorderSide(color: AppColors.pink, width: 3)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _replyTo!.senderId == _myUid ? 'You' : widget.otherUser.fullName,
                                  style: const TextStyle(color: AppColors.pink, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _replyTo!.text.isNotEmpty ? _replyTo!.text : '📎 ${_replyTo!.mediaType}',
                                  style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _replyTo = null),
                            child: const Icon(Icons.close, size: 18, color: AppColors.mutedText),
                          ),
                        ],
                      ),
                    ),
                  if (_isSendingMedia)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: LinearProgressIndicator(),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: glowShadow(blur: 6, spread: 0.5),
                    ),
                    child: _isRecording
                        ? Row(
                            children: [
                              const SizedBox(width: 16),
                              const Icon(Icons.mic, color: Colors.red, size: 20),
                              const SizedBox(width: 8),
                              StreamBuilder<int>(
                                stream: _recordSecondsController.stream,
                                initialData: 0,
                                builder: (_, snap) {
                                  final s = snap.data ?? 0;
                                  final label =
                                      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
                                  return Text(label,
                                      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16));
                                },
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: _cancelRecording,
                                child: const Text('Cancel', style: TextStyle(color: AppColors.mutedText)),
                              ),
                              IconButton(
                                style: _noHoverStyle,
                                icon: const Icon(Icons.send, color: AppColors.pink),
                                onPressed: _sendRecording,
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Builder(
                                builder: (btnCtx) => IconButton(
                                  style: _noHoverStyle,
                                  icon: const Icon(Icons.add_circle_outline, color: AppColors.pink),
                                  onPressed: () => _showAttachmentMenu(btnCtx),
                                ),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _controller,
                                  decoration: const InputDecoration(
                                    hintText: 'Type a message...',
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 14),
                                  ),
                                  onSubmitted: (_) => _send(),
                                ),
                              ),
                              IconButton(
                                style: _noHoverStyle,
                                icon: const Icon(Icons.mic_none, color: AppColors.mutedText),
                                onPressed: _openRecorder,
                              ),
                              IconButton(
                                style: _noHoverStyle,
                                icon: const Icon(Icons.send, color: AppColors.pink),
                                onPressed: _send,
                              ),
                            ],
                          ),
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

// ── Date separator ────────────────────────────────────────────────────────

class _DateSeparator extends StatelessWidget {
  final DateTime? date;
  const _DateSeparator({this.date});

  String _label() {
    if (date == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date!.year, date!.month, date!.day);
    if (day == today) return 'Today';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${date!.day.toString().padLeft(2, '0')}/${date!.month.toString().padLeft(2, '0')}/${date!.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(_label(),
                style: const TextStyle(color: AppColors.mutedText, fontSize: 12, fontWeight: FontWeight.w500)),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

