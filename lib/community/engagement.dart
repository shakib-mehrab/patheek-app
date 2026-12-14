// Likes, dislikes and reviews on food / stay / market listings: {coll}/{id}/likes|dislikes|comments plus the
// engagement/summary counters, written exactly like the website's engagementService (the rules check the counters).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import 'auth.dart';
import 'ui.dart';

class Comment {
  final String id, userId, displayName, photoURL, text;
  final DateTime? createdAt;
  final bool edited;
  Comment(this.id, Map<String, dynamic> d)
      : userId = d['userId'] ?? '',
        displayName = d['displayName'] ?? '',
        photoURL = d['photoURL'] ?? '',
        text = d['text'] ?? '',
        createdAt = (d['createdAt'] as Timestamp?)?.toDate(),
        edited = d['isEdited'] == true;
}

class Engagement {
  final String coll, id;
  Engagement(this.coll, this.id);
  DocumentReference<Map<String, dynamic>> get _summary => db.doc('$coll/$id/engagement/summary');
  DocumentReference<Map<String, dynamic>> _mark(String kind, String uid) => db.doc('$coll/$id/$kind/$uid');

  Future<({int likes, int dislikes, int comments})> summary() async {
    final s = await _summary.get();
    final d = s.data() ?? {};
    int n(String k) => (d[k] as num?)?.toInt() ?? 0;
    return (likes: n('likesCount'), dislikes: n('dislikesCount'), comments: n('commentsCount'));
  }

  Future<({bool liked, bool disliked})> mine(String uid) async {
    final r = await Future.wait([_mark('likes', uid).get(), _mark('dislikes', uid).get()]);
    return (liked: r[0].exists, disliked: r[1].exists);
  }

  /// [kind] is 'likes' or 'dislikes'. Same batch shape as toggleLike / toggleDislike on the web.
  Future<void> toggle(String kind) async {
    final uid = Auth.me!.uid;
    final other = kind == 'likes' ? 'dislikes' : 'likes';
    final field = kind == 'likes' ? 'likesCount' : 'dislikesCount';
    final otherField = kind == 'likes' ? 'dislikesCount' : 'likesCount';
    final r = await Future.wait([_mark(kind, uid).get(), _mark(other, uid).get()]);
    final b = db.batch();
    if (r[0].exists) {
      b.delete(_mark(kind, uid));
      b.set(_summary, {field: FieldValue.increment(-1)}, SetOptions(merge: true));
    } else {
      b.set(_mark(kind, uid), {'userId': uid, 'displayName': Auth.name, 'createdAt': FieldValue.serverTimestamp()});
      final change = <String, dynamic>{field: FieldValue.increment(1)};
      if (r[1].exists) {
        b.delete(_mark(other, uid));
        change[otherField] = FieldValue.increment(-1);
      }
      b.set(_summary, change, SetOptions(merge: true));
    }
    await b.commit();
  }

  Future<List<Comment>> comments() async {
    final s = await db.collection('$coll/$id/comments').orderBy('createdAt', descending: true).limit(100).get();
    return [for (final d in s.docs) Comment(d.id, d.data())];
  }

  Future<void> addComment(String text) async {
    final u = Auth.me!;
    final b = db.batch();
    b.set(db.collection('$coll/$id/comments').doc(), {
      'userId': u.uid,
      'displayName': Auth.name,
      'photoURL': u.photoURL ?? '',
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'isEdited': false,
    });
    b.set(_summary, {'commentsCount': FieldValue.increment(1)}, SetOptions(merge: true));
    await b.commit();
  }

  Future<void> deleteComment(String commentId) async {
    final b = db.batch();
    b.delete(db.doc('$coll/$id/comments/$commentId'));
    b.set(_summary, {'commentsCount': FieldValue.increment(-1)}, SetOptions(merge: true));
    await b.commit();
  }
}

/// Like / dislike counts and the review thread for one listing.
class EngagementSection extends StatefulWidget {
  final String coll, id;
  const EngagementSection({super.key, required this.coll, required this.id});
  @override
  State<EngagementSection> createState() => _EngagementSectionState();
}

class _EngagementSectionState extends State<EngagementSection> {
  late final e = Engagement(widget.coll, widget.id);
  ({int likes, int dislikes, int comments}) sum = (likes: 0, dislikes: 0, comments: 0);
  ({bool liked, bool disliked}) my = (liked: false, disliked: false);
  List<Comment>? list;
  bool busy = false, posting = false;
  final ctl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([e.summary(), e.comments(), if (Auth.me != null) e.mine(Auth.me!.uid)]);
      if (!mounted) return;
      setState(() {
        sum = r[0] as ({int likes, int dislikes, int comments});
        list = r[1] as List<Comment>;
        if (r.length > 2) my = r[2] as ({bool liked, bool disliked});
      });
    } catch (_) {
      if (mounted) setState(() => list = []);
    }
  }

  Future<void> _toggle(String kind) async {
    if (!requireLogin(context, tx('লাইক দিতে লগইন করুন', 'Log in to like'))) return;
    setState(() => busy = true);
    try {
      await e.toggle(kind);
      final r = await Future.wait([e.summary(), e.mine(Auth.me!.uid)]);
      if (mounted) setState(() { sum = r[0] as ({int likes, int dislikes, int comments}); my = r[1] as ({bool liked, bool disliked}); });
    } catch (_) {
      if (mounted) toast(context, tx('হয়নি, আবার চেষ্টা করুন।', 'Didn\'t work, please try again.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _post() async {
    if (!requireLogin(context, tx('রিভিউ লিখতে লগইন করুন', 'Log in to write a review'))) return;
    final t = ctl.text.trim();
    if (t.length < 3) return;
    setState(() => posting = true);
    try {
      await e.addComment(t.length > 1000 ? t.substring(0, 1000) : t);
      ctl.clear();
      await _load();
    } catch (_) {
      if (mounted) toast(context, tx('পোস্ট হয়নি, আবার চেষ্টা করুন।', 'Couldn\'t post, please try again.'));
    } finally {
      if (mounted) setState(() => posting = false);
    }
  }

  Future<void> _delete(Comment c) async {
    try {
      await e.deleteComment(c.id);
      await _load();
    } catch (_) {
      if (mounted) toast(context, tx('মোছা যায়নি।', 'Couldn\'t delete.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget thumb(String kind, IconData on, IconData off, bool sel, int n, Color c) => OutlinedButton.icon(
          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: sel ? c : C.foreground, side: BorderSide(color: sel ? c : C.border)),
          onPressed: busy ? null : () => _toggle(kind),
          icon: Icon(sel ? on : off, size: 18),
          label: Text(bn(n)),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        thumb('likes', Icons.thumb_up, Icons.thumb_up_alt_outlined, my.liked, sum.likes, C.primary),
        const SizedBox(width: 8),
        thumb('dislikes', Icons.thumb_down, Icons.thumb_down_alt_outlined, my.disliked, sum.dislikes, C.destructive),
        const Spacer(),
        Text('${bn(sum.comments)} ${tx('টি রিভিউ', 'reviews')}', style: TextStyle(fontSize: 13, color: C.mutedFg)),
      ]),
      const SizedBox(height: 10),
      TextField(
        controller: ctl,
        minLines: 1,
        maxLines: 4,
        maxLength: 1000,
        decoration: InputDecoration(
          hintText: tx('আপনার অভিজ্ঞতা লিখুন…', 'Share your experience…'),
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: C.border)),
          suffixIcon: IconButton(onPressed: posting ? null : _post, icon: posting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.send, color: C.primary)),
        ),
      ),
      const SizedBox(height: 8),
      if (list == null)
        const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
      else if (list!.isEmpty)
        Text(tx('এখনো কোনো রিভিউ নেই। প্রথম রিভিউটা আপনিই লিখুন!', 'No reviews yet. Be the first to write one!'), style: TextStyle(fontSize: 13, color: C.mutedFg))
      else
        for (final c in list!)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: C.muted, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(c.displayName.isEmpty ? tx('একজন পথিক', 'A Pathik user') : c.displayName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                  if (c.createdAt != null) Text(shortDate(c.createdAt!), style: TextStyle(fontSize: 11.5, color: C.mutedFg)),
                  if (c.userId == Auth.me?.uid) InkWell(onTap: () => _delete(c), child: Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.delete_outline, size: 18, color: C.mutedFg))),
                ]),
                const SizedBox(height: 2),
                Text(c.text, style: const TextStyle(fontSize: 14)),
              ]),
            ),
          ),
    ]);
  }
}
