import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_audio/just_audio.dart';
import '../core/theme/app_theme.dart';
import '../models/chat_message.dart';
import '../services/translation_service.dart';

class ChatBubble extends StatefulWidget {
  final ChatMessage message;
  final bool isMe;
  final VoidCallback? onReply;
  final void Function(BuildContext)? onOptions;
  final String senderPhotoUrl;
  final String senderName;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.onOptions,
    this.onReply,
    this.senderPhotoUrl = '',
    this.senderName = '',
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  String? _translated;
  bool _translating = false;
  bool _showTranslation = false;

  Future<void> _translate() async {
    if (_translated != null) {
      setState(() => _showTranslation = !_showTranslation);
      return;
    }
    setState(() => _translating = true);
    final result = await TranslationService.translate(widget.message.text);
    if (!mounted) return;
    if (result != null) {
      setState(() {
        _translating = false;
        _translated = result;
        _showTranslation = true;
      });
    } else {
      // Failed or already English — reset so user can retry
      setState(() => _translating = false);
    }
  }

  // single grey tick = sent (read: false), double blue = opened by other person (read: true).
  // Only shown on messages I sent (isMe = true).
  List<Widget> _buildTicks() {
    if (!widget.isMe) return [];
    if (widget.message.read) {
      return [
        const SizedBox(width: 4),
        Stack(
          children: [
            Icon(Icons.check, size: 12, color: Colors.lightBlueAccent),
            Padding(
              padding: const EdgeInsets.only(left: 5),
              child: Icon(Icons.check, size: 12, color: Colors.lightBlueAccent),
            ),
          ],
        ),
      ];
    }
    return [
      const SizedBox(width: 4),
      Icon(Icons.check, size: 12, color: Colors.white.withValues(alpha: 0.7)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final isMe = widget.isMe;
    final time = message.sentAt != null ? DateFormat('HH:mm').format(message.sentAt!) : '';
    final canTranslate = !isMe && message.text.isNotEmpty;

    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.65),
      decoration: BoxDecoration(
        color: isMe ? AppColors.sent : AppColors.received,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(isMe ? 18 : 4),
          bottomRight: Radius.circular(isMe ? 4 : 18),
        ),
      ),
      child: IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.replyToId.isNotEmpty) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border: Border(
                    left: BorderSide(color: Colors.white.withValues(alpha: 0.7), width: 3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.replyToSender,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message.replyToText.isNotEmpty ? message.replyToText : '📎 Media',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
            if (message.mediaType == 'image' && message.mediaUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(message.mediaUrl, width: 200, fit: BoxFit.cover),
              ),
            if (message.mediaType == 'video' && message.mediaUrl.isNotEmpty)
              _VideoThumb(url: message.mediaUrl),
            if (message.mediaType == 'audio' && message.mediaUrl.isNotEmpty)
              _AudioPlayer(url: message.mediaUrl),
            if (message.mediaType == 'doc' && message.mediaUrl.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.insert_drive_file_outlined, color: Colors.white70, size: 20),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      message.mediaUrl.split('/').last.split('?').first,
                      style: const TextStyle(color: Colors.white, fontSize: 13, decoration: TextDecoration.underline),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            if (message.text.isNotEmpty) ...[
              if (message.mediaUrl.isNotEmpty) const SizedBox(height: 6),
              Text(message.text,
                  style: const TextStyle(color: Colors.white, fontSize: 15)),
              if (_showTranslation && _translated != null) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _translated!,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13,
                        fontStyle: FontStyle.italic),
                  ),
                ),
              ],
              if (canTranslate)
                GestureDetector(
                  onTap: _translate,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: _translating
                        ? SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: Colors.white.withValues(alpha: 0.7)),
                          )
                        : Text(
                            _showTranslation ? 'Hide translation' : 'Translate',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 11,
                                decoration: TextDecoration.underline,
                                decorationColor:
                                    Colors.white.withValues(alpha: 0.65)),
                          ),
                  ),
                ),
            ],
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (message.edited)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text('edited',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10)),
                  ),
                if (time.isNotEmpty)
                  Text(time,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10)),
                ..._buildTicks(),
              ],
            ),
          ],
        ),
      ),
    );

    final dotsBtn = widget.onOptions != null
        ? Builder(
            builder: (btnCtx) => IconButton(
              onPressed: () => widget.onOptions!(btnCtx),
              icon: Icon(Icons.more_vert,
                  size: 18, color: AppColors.mutedText.withValues(alpha: 0.7)),
              style: ButtonStyle(
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 4)),
                minimumSize: WidgetStateProperty.all(Size.zero),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          )
        : const SizedBox(width: 26);

    final avatar = Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        image: widget.senderPhotoUrl.isNotEmpty
            ? DecorationImage(image: NetworkImage(widget.senderPhotoUrl), fit: BoxFit.cover)
            : null,
        color: AppColors.mutedText,
      ),
      child: widget.senderPhotoUrl.isEmpty
          ? Center(
              child: Text(
                widget.senderName.isNotEmpty ? widget.senderName[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            )
          : null,
    );

    return _SwipeToReply(
      isMe: isMe,
      onReply: widget.onReply,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: isMe
              ? [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      bubble,
                      Positioned(bottom: -10, right: 0, child: avatar),
                    ],
                  ),
                  const SizedBox(width: 4),
                  dotsBtn,
                ]
              : [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      bubble,
                      Positioned(bottom: -10, left: 0, child: avatar),
                    ],
                  ),
                  const SizedBox(width: 4),
                  dotsBtn,
                ],
        ),
      ),
    );
  }
}


// ── Swipe-to-reply wrapper ────────────────────────────────────────────────────

class _SwipeToReply extends StatefulWidget {
  final bool isMe;
  final VoidCallback? onReply;
  final Widget child;
  const _SwipeToReply({required this.isMe, required this.onReply, required this.child});

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply>
    with SingleTickerProviderStateMixin {
  double _dragX = 0;
  bool _triggered = false;
  late final AnimationController _snapBack;

  // How far the user must drag to trigger reply
  static const double _threshold = 60;

  @override
  void initState() {
    super.initState();
    _snapBack = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _snapBack.dispose();
    super.dispose();
  }

  void _onUpdate(DragUpdateDetails d) {
    if (widget.onReply == null) return;
    // My messages swipe left (negative), others swipe right (positive)
    final delta = widget.isMe ? d.delta.dx : d.delta.dx;
    final next = _dragX + delta;
    // Clamp: my messages only go left up to -_threshold*1.2, others only right
    if (widget.isMe) {
      if (next > 0) return;
      setState(() => _dragX = next.clamp(-_threshold * 1.2, 0));
    } else {
      if (next < 0) return;
      setState(() => _dragX = next.clamp(0, _threshold * 1.2));
    }
    if (!_triggered && _dragX.abs() >= _threshold) {
      _triggered = true;
    }
  }

  void _onEnd(DragEndDetails _) {
    if (_triggered) widget.onReply?.call();
    _triggered = false;
    setState(() => _dragX = 0);
  }

  @override
  Widget build(BuildContext context) {
    final showIcon = _dragX.abs() > 10;
    final iconOpacity = (_dragX.abs() / _threshold).clamp(0.0, 1.0);
    final icon = Opacity(
      opacity: iconOpacity,
      child: const Icon(Icons.reply_rounded, color: AppColors.pink, size: 22),
    );

    return GestureDetector(
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      child: Stack(
        alignment: widget.isMe ? Alignment.centerRight : Alignment.centerLeft,
        children: [
          if (showIcon)
            Positioned(
              left: widget.isMe ? null : 0,
              right: widget.isMe ? 0 : null,
              child: icon,
            ),
          Transform.translate(
            offset: Offset(_dragX, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

// Video thumbnail with play icon overlay
class _VideoThumb extends StatelessWidget {
  final String url;
  const _VideoThumb({required this.url});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            // Cloudinary auto-generates a thumbnail by replacing /video/upload/ with /video/upload/so_0/
            url.replaceFirst('/video/upload/', '/video/upload/so_0/').replaceAll(RegExp(r'\.\w+$'), '.jpg'),
            width: 200,
            height: 130,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 200,
              height: 130,
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
        ),
      ],
    );
  }
}

// Inline audio player with play/pause + progress
class _AudioPlayer extends StatefulWidget {
  final String url;
  const _AudioPlayer({required this.url});

  @override
  State<_AudioPlayer> createState() => _AudioPlayerState();
}

class _AudioPlayerState extends State<_AudioPlayer> {
  late final AudioPlayer _player;
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _player.setUrl(widget.url).then((_) {
      if (mounted) setState(() => _duration = _player.duration ?? Duration.zero);
    });
    _player.positionStream.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _player.playerStateStream.listen((s) {
      if (mounted) setState(() => _playing = s.playing);
      // When playback finishes, seek back to start so it's ready to play again
      if (s.processingState == ProcessingState.completed) {
        _player.seek(Duration.zero);
        _player.pause();
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _duration.inMilliseconds > 0
        ? _position.inMilliseconds / _duration.inMilliseconds
        : 0.0;
    return SizedBox(
      width: 200,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _playing ? _player.pause() : _player.play(),
            child: Icon(
              _playing ? Icons.pause_circle_filled : Icons.play_circle_filled,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                  minHeight: 3,
                ),
                const SizedBox(height: 3),
                Text(_fmt(_position), style: const TextStyle(color: Colors.white70, fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
