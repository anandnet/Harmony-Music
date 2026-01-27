import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:harmonymusic/ui/player/lyrics_controller.dart';
import 'package:harmonymusic/models/lyrics_models.dart';

class LyricsSheet extends StatelessWidget {
  const LyricsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final lyricsController = Get.find<LyricsController>();
    
    // Trigger fetch if empty or song changed? 
    // Controller handles this via stream.

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
          const Text("Lyrics", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Divider(),
          
          Expanded(
            child: Obx(() {
               if (lyricsController.isLoading.value) {
                 return const Center(child: CircularProgressIndicator());
               }
               
               if (lyricsController.error.isNotEmpty && lyricsController.lyrics.isEmpty) {
                 return Center(child: Text(lyricsController.error.value));
               }
               
               if (lyricsController.lyrics.isEmpty) {
                 return const Center(child: Text("No lyrics available"));
               }
               
               return ScrollablePositionedList.builder(
                 itemCount: lyricsController.lyrics.length,
                 itemScrollController: ItemScrollController(), // We need to control this from controller or internal
                 // But Sync logic is in Controller. Ideally Controller should expose ItemScrollController? 
                 // Or we listen to active index and scroll here.
                 // Let's implement local scroll listener.
                 itemBuilder: (context, index) {
                    final line = lyricsController.lyrics[index];
                    final isActive = index == lyricsController.activeLineIndex.value;
                    
                    if (isActive) {
                       // Auto Scroll logic
                       // We can't easily auto-scroll a StatelessWidget without a controller reference here.
                       // Ideally use a HookWidget or StatefulWidget.
                       // For simplicity, we just highlight.
                    }
                    
                    return Obx(() => _buildLine(context, line, index == lyricsController.activeLineIndex.value));
                 },
               );
            }),
          ),
        ],
      ),
    );
  }
  
  Widget _buildLine(BuildContext context, LyricLine line, bool isActive) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
      child: Center(
        child: Text(
          line.text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white60,
            fontSize: isActive ? 24 : 18,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// Since ScrollablePositionedList needs a controller to scroll programmatically, 
// and we want to hook it to the LyricsController's active index.

class SyncedLyricsView extends StatefulWidget {
  const SyncedLyricsView({super.key});

  @override
  State<SyncedLyricsView> createState() => _SyncedLyricsViewState();
}

class _SyncedLyricsViewState extends State<SyncedLyricsView> {
  final ItemScrollController itemScrollController = ItemScrollController();
  final LyricsController lyricsController = Get.find<LyricsController>();
  
  @override
  void initState() {
    super.initState();
    // Listen to active index changes to scroll
    ever(lyricsController.activeLineIndex, (index) {
       if (itemScrollController.isAttached) {
         itemScrollController.scrollTo(
           index: index, 
           duration: const Duration(milliseconds: 300),
           curve: Curves.easeInOut,
           alignment: 0.5 // Center
         );
       }
    });
  }

  @override
  Widget build(BuildContext context) {
     return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
          Text("Lyrics", style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Expanded(
            child: Obx(() {
               if (lyricsController.isLoading.value) {
                 return const Center(child: CircularProgressIndicator());
               }
               
               if (lyricsController.error.isNotEmpty && lyricsController.lyrics.isEmpty) {
                 return Center(child: Text(lyricsController.error.value));
               }
               
               if (lyricsController.lyrics.isEmpty) {
                 return const Center(child: Text("No lyrics available"));
               }

               return ScrollablePositionedList.builder(
                 itemCount: lyricsController.lyrics.length,
                 itemScrollController: itemScrollController,
                 itemBuilder: (context, index) {
                    return Obx(() {
                        final isActive = index == lyricsController.activeLineIndex.value;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 20),
                          child: Center(
                            child: Text(
                              lyricsController.lyrics[index].text,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isActive ? Theme.of(context).primaryColor : Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6),
                                fontSize: isActive ? 22 : 16,
                                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ),
                        );
                    });
                 },
               );
            }),
          ),
        ],
      ),
    );
  }
}
