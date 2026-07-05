import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/chat_message.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../services/firestore_service.dart';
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

  @override
  void initState() {
    super.initState();
    _myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
    _chatId = _firestore.chatIdFor(_myUid, widget.otherUser.uid);
    _firestore.markChatAsRead(_myUid, widget.otherUser.uid);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _recorder.dispose();
    super.dispose();
  }

  void _showMessageOptions(ChatMessage msg) {
    final isSender = msg.senderId == _myUid;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            // Sender: edit + delete for everyone
            if (isSender) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: AppColors.maroon),
                title: const Text('Edit message'),
                onTap: () { Navigator.pop(context); _editMessage(msg); },
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
                title: const Text('Delete for everyone', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  await _firestore.deleteMessage(_chatId, msg.id, forEveryone: true, myUid: _myUid);
                },
              ),
            ],
            // Receiver: delete for me only
            if (!isSender)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Delete for me', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  await _firestore.deleteMessage(_chatId, msg.id, forEveryone: false, myUid: _myUid);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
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
                await _firestore.editMessage(_chatId, msg.id, newText);
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(color: AppColors.pink)),
          ),
        ],
      ),
    );
  }

  void _showAttachmentSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _AttachOption(
                icon: Icons.image_outlined,
                label: 'Image',
                color: Colors.pinkAccent,
                onTap: () { Navigator.pop(context); _pickMedia(ImageSource.gallery, 'image'); },
              ),
              _AttachOption(
                icon: Icons.videocam_outlined,
                label: 'Video',
                color: Colors.deepPurpleAccent,
                onTap: () { Navigator.pop(context); _pickMedia(ImageSource.gallery, 'video'); },
              ),
              _AttachOption(
                icon: Icons.insert_drive_file_outlined,
                label: 'Document',
                color: Colors.blueAccent,
                onTap: () { Navigator.pop(context); _pickDoc(); },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickMedia(ImageSource source, String type) async {
    final picker = ImagePicker();
    final XFile? file = type == 'image'
        ? await picker.pickImage(source: source, imageQuality: 80)
        : await picker.pickVideo(source: source);
    if (file == null) return;
    setState(() => _isSendingMedia = true);
    final url = await CloudinaryService.uploadFile(File(file.path), type);
    setState(() => _isSendingMedia = false);
    if (url == null || !mounted) return;
    await _firestore.sendMessage(
      myUid: _myUid, otherUid: widget.otherUser.uid,
      text: '', mediaUrl: url, mediaType: type,
    );
    _scrollToBottom();
  }

  Future<void> _pickDoc() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.single.path == null) return;
    setState(() => _isSendingMedia = true);
    final url = await CloudinaryService.uploadFile(File(result.files.single.path!), 'raw');
    setState(() => _isSendingMedia = false);
    if (url == null || !mounted) return;
    await _firestore.sendMessage(
      myUid: _myUid, otherUid: widget.otherUser.uid,
      text: '', mediaUrl: url, mediaType: 'doc',
    );
    _scrollToBottom();
  }

  Future<void> _startRecording() async {
    if (!await _recorder.hasPermission()) return;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    setState(() => _isRecording = true);
  }

  Future<void> _stopAndSendRecording() async {
    final path = await _recorder.stop();
    setState(() => _isRecording = false);
    if (path == null) return;
    setState(() => _isSendingMedia = true);
    final url = await CloudinaryService.uploadFile(File(path), 'video'); // Cloudinary uses 'video' for audio
    setState(() => _isSendingMedia = false);
    if (url == null || !mounted) return;
    await _firestore.sendMessage(
      myUid: _myUid, otherUid: widget.otherUser.uid,
      text: '', mediaUrl: url, mediaType: 'audio',
    );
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
    _controller.clear();
    await _firestore.sendMessage(myUid: _myUid, otherUid: widget.otherUser.uid, text: text);
    _scrollToBottom();
  }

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
            Text(widget.otherUser.fullName.isNotEmpty
                ? widget.otherUser.fullName
                : widget.otherUser.username),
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
                if (messages.isEmpty) {
                  return const Center(child: Text('Say hello 👋'));
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
                  }
                });
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final msg = messages[i];
                    final myProfile = context.read<AppAuthProvider>().profile;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ChatBubble(
                        message: msg,
                        isMe: msg.senderId == _myUid,
                        onOptions: () => _showMessageOptions(msg),
                        senderPhotoUrl: msg.senderId == _myUid
                            ? (myProfile?.photoUrl ?? '')
                            : widget.otherUser.photoUrl,
                        senderName: msg.senderId == _myUid
                            ? (myProfile?.fullName ?? '')
                            : widget.otherUser.fullName,
                      ),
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
                  if (_isSendingMedia)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: LinearProgressIndicator(),
                    ),
                  if (_isRecording)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.fiber_manual_record, color: Colors.red, size: 12),
                          const SizedBox(width: 6),
                          Text('Recording...', style: TextStyle(color: AppColors.mutedText, fontSize: 13)),
                        ],
                      ),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: glowShadow(blur: 6, spread: 0.5),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, color: AppColors.pink),
                          onPressed: _showAttachmentSheet,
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
                        GestureDetector(
                          onLongPressStart: (_) => _startRecording(),
                          onLongPressEnd: (_) => _stopAndSendRecording(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              _isRecording ? Icons.mic : Icons.mic_none,
                              color: _isRecording ? Colors.red : AppColors.mutedText,
                            ),
                          ),
                        ),
                        IconButton(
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

class _AttachOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AttachOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}
