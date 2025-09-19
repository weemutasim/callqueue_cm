import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:video_player/video_player.dart';
import '../fonts/appFonts.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with TickerProviderStateMixin {
  final List<Image> _images = List.generate(12, (i) => Image.asset('assets/images/c${i+1}.jpg', fit: BoxFit.fill));

  IO.Socket? _socket;
  AudioPlayer _audioPlayer = AudioPlayer();
  late VideoPlayerController _videoController;
  late AnimationController _controller, _controller2, _controller3;
  late Animation<RelativeRect> _animation, _animation2, _animation3;

  List<String> _data = [];
  List<String> _sound = [];
  int _channelGroup = 1;
  int _selectSound = 1;
  int channel = 0;

  bool _show = false;
  bool _isPlaying = false;
  bool _soundExpanded = false;

  @override
  void initState() {
    socketIO();
    _audioPlayer = AudioPlayer(
      handleInterruptions: false,
      androidApplyAudioAttributes: false,
    );

    _videoController = VideoPlayerController.asset('assets/videos/waitpage.mp4')
      ..initialize().then((_) {
        _videoController.setLooping(true);
        _videoController.setVolume(0.0);
        _videoController.play();
      }
    );

    //Animation left
    _controller = createController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _animation = createAnimation(
      _controller,
      const RelativeRect.fromLTRB(110, 0, -110, 0),
      const RelativeRect.fromLTRB(-110, 0, 110, 0),
    );
    _controller.forward();

    //Animation right
    _controller2 = createController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _animation2 = createAnimation(
      _controller2,
      const RelativeRect.fromLTRB(-110, 0, 110, 0),
      const RelativeRect.fromLTRB(110, 0, -110, 0),
    );
    _controller2.forward();

    //Animation top
    _controller3 = createController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _animation3 = createAnimation(
      _controller3,
      const RelativeRect.fromLTRB(0, -90, 0, 90),
      const RelativeRect.fromLTRB(0, 90, 0, -90),
    );
    _controller3.forward();

    super.initState();
  }

  @override
  void dispose() {
    _socket!.close();
    _videoController.dispose();
    _audioPlayer.dispose();

    _controller.dispose();
    _controller2.dispose();
    _controller3.dispose();

    super.dispose();
  }

  AnimationController createController({required TickerProvider vsync, required Duration duration}) {
    final controller = AnimationController(vsync: vsync, duration: duration);
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        controller.reverse();
      } else if (status == AnimationStatus.dismissed) {
        controller.forward();
      }
    });
    return controller;
  }

  Animation<RelativeRect> createAnimation(AnimationController controller, RelativeRect begin, RelativeRect end) {
    return RelativeRectTween(begin: begin, end: end).animate(controller);
  }

  void socketIO(){
    _socket = IO.io("http://220.200.30.45:3000", IO.OptionBuilder().setTransports(['websocket']).enableForceNewConnection().setExtraHeaders({'foo': 'callqueue'}).build());
    _socket?.connect();
    _socket!.io
      ..disconnect()
      ..connect();
    _socket!.on('channeldata', (data) {
      // print('channeldata: >>>>>>> $data');

      int num = data['channel'];
      if(num >= _channelGroup && num <= (_channelGroup + 5)) {
        _data.add(data['channel']);
        _sound.addAll(['assets/songs/n${data['channel']}.mp3']);

        if(!_isPlaying) {
          nextQueue();
          soundPlayQueue();
        }
      }
    });
  }

  void nextQueue() async {
    _videoController.pause();
    setState(() {
      _show = true;
    });
    while(_data.isNotEmpty){
      String currentQueue = _data.first;
      setState(() {
        channel = int.tryParse(currentQueue) ?? 0;
      });
      await Future.delayed(const Duration(milliseconds: 4500));
      _data.removeAt(0);
    }
    setState(() {
      _show = false;
    });
    _videoController.play();
  }

  Future<void> soundPlayQueue() async {
    _isPlaying = true;
    while (_sound.isNotEmpty) {
      String file = _sound.removeAt(0);

      try {
        await _audioPlayer.setAsset(file);
        await _audioPlayer.setSpeed(1);
        await _audioPlayer.setVolume(1.0);
        await _audioPlayer.play();
        await _audioPlayer.playerStateStream.firstWhere((state) => state.processingState == ProcessingState.completed);
      } catch (e, stackTrace) {
        print("Error playing file: $file, Error: $e");
        print(stackTrace);
      }
    }
    _isPlaying = false;
  }


  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    double height = MediaQuery.of(context).size.height;

    for (var img in _images) {
      precacheImage(img.image, context);
    }

    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.blue),
              child: Text('Channel', style: TextStyle(color: Colors.white, fontFamily: AppFonts.traJanProBold, fontSize: 30)),
            ),
            setChannel('Channel 1 - 6', _channelGroup, 1, () {
              setState(() {
                  _channelGroup = 1;
                });
                Navigator.pop(context);
            }),
            setChannel('Channel 7 - 12', _channelGroup, 7, () {
              setState(() {
                  _channelGroup = 7;
                });
                Navigator.pop(context);
            }),
            ExpansionTile(
              title: Text('Set Sound', style: TextStyle(fontSize: 25, fontFamily: AppFonts.traJanProBold, color: Colors.black)),
              initiallyExpanded: _soundExpanded,
              onExpansionChanged: (expanded) {
                setState(() {
                  _soundExpanded = expanded;
                });
              },
              children: List.generate(5, (index) {
                int soundIndex = index + 1;
                return setSound(
                  'Sound $soundIndex',
                  _selectSound,
                  soundIndex,
                  () {
                    setState(() {
                      _selectSound = soundIndex;
                    });
                    Navigator.pop(context);
                  },
                );
              }),
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              SizedBox(
                width: width,
                height: height,
                child: AspectRatio(
                 aspectRatio: _videoController.value.aspectRatio,
                 child: VideoPlayer(_videoController),
               ),
              ),
              if(_show) ...[
                SizedBox(
                  width: width,
                  height: height,
                  child: _images[channel - 1],
                ),
                PositionedTransition(
                  rect: _channelGroup == 1 ? (channel == 5 || channel == 6) ? _animation3 : _animation : _animation2,
                  child: Transform.scale(
                    scale: 0.4,
                    child: FractionalTranslation(
                      translation: const Offset(0.0, 0.70),
                      child: _channelGroup == 1 ? (channel == 5 || channel == 6)
                        ? Image.asset('assets/images/enter_arrow3.png')
                        : Image.asset('assets/images/enter_arrow.png')
                        : Image.asset('assets/images/enter_arrow2.png'),
                    ),
                  ),
                ),
              ],
              /* Positioned(
                top: 30,
                left: 0,
                child: ElevatedButton(onPressed: () {
                  /* _data.add('2');
                  _sound.addAll(['assets/songs/n2.mp3']); */
                  
                  int num = 2;
                  if(num >= _channelGroup && num <= _channelGroup + 6) {
                    _data.add(num.toString());
                    _sound.addAll(['assets/songs/n$num.mp3']);

                    if(!_isPlaying) {
                      nextQueue();
                      soundPlayQueue();
                    }
                  }
                }, child: const Text('TH'))
              ),
              Positioned(
                top: 80,
                left: 0,
                child: ElevatedButton(onPressed: () {
                  /* int chn = 8;
                  _data.add(chn.toString());
                  _sound.addAll(['assets/songs/n8.mp3']); */
                  
                  int num = 8;
                  if(num >= _channelGroup && num <= _channelGroup + 5) {
                    _data.add(num.toString());
                    _sound.addAll(['assets/songs/n$num.mp3']);

                    if(!_isPlaying) {
                      nextQueue();
                      soundPlayQueue();
                    }
                  }
                }, child: const Text('TH'))
              ),
              Positioned(
                top: 130,
                left: 0,
                child: ElevatedButton(onPressed: () {
                  /* _data.add('5');
                  _sound.addAll(['assets/songs/n5.mp3']);
                  print('data >> $_data'); */

                  int num = 5;
                  if(num >= _channelGroup && num <= _channelGroup + 5) {
                    _data.add(num.toString());
                    _sound.addAll(['assets/songs/n$num.mp3']);

                    if(!_isPlaying) {
                      nextQueue();
                      soundPlayQueue();
                    }
                  }
                }, child: const Text('TH'))
              ),
              Positioned(
                top: 180,
                left: 0,
                child: ElevatedButton(
                  onPressed: () {
                    int num = 12;
                    if(num >= _channelGroup && num <= _channelGroup + 5) {
                      _data.add(num.toString());
                      _sound.addAll(['assets/songs/n$num.mp3']);

                      if(!_isPlaying) {
                        nextQueue();
                        soundPlayQueue();
                      }
                  }
                }, child: const Text('EN')) 
              ),
              Positioned(
                top: 240,
                left: 0,
                child: ElevatedButton(
                  onPressed: () {
                    int num = 6;
                    if(num >= _channelGroup && num <= _channelGroup + 5) {
                      _data.add(num.toString());
                      _sound.addAll(['assets/songs/n$num.mp3']);

                      if(!_isPlaying) {
                        nextQueue();
                        soundPlayQueue();
                      }
                  }
                }, child: const Text('EN')) 
              ),
              Positioned(
                top: 280,
                left: 0,
                child: ElevatedButton(
                  onPressed: () {
                    int num = 7;
                    if(num >= _channelGroup && num <= _channelGroup + 5) {
                      _data.add(num.toString());
                      _sound.addAll(['assets/songs/n$num.mp3']);

                      if(!_isPlaying) {
                        nextQueue();
                        soundPlayQueue();
                      }
                  }
                }, child: const Text('EN')) 
              ),
              Positioned(
                top: 320,
                left: 0,
                child: ElevatedButton(
                  onPressed: () {
                    int num = 3;
                    if(num >= _channelGroup && num <= _channelGroup + 5) {
                      _data.add(num.toString());
                      _sound.addAll(['assets/songs/g3.wav']);

                      if(!_isPlaying) {
                        nextQueue();
                        soundPlayQueue();
                      }
                  }
                }, child: const Text('EN')) 
              ), */
            ],
          );
        }
      )
    );
  }

  Widget setChannel(String title, int channel, int num, VoidCallback? ontap) {
    return ListTile(
      selected: channel == num,  
      selectedTileColor: Colors.blue.shade200,
      title: Text(title, style: TextStyle(fontFamily: AppFonts.traJanPro, fontSize: 20, color: Colors.black)),
      onTap: ontap
    );
  }

  Widget setSound(String title, int sound, int num, VoidCallback? ontap) {
    return ListTile(
      selected: sound == num,  
      selectedTileColor: Colors.blue.shade200,
      title: Text(title, style: TextStyle(fontSize: 20, fontFamily: AppFonts.traJanPro, color: Colors.black)),
      onTap: ontap
    );
  }
}