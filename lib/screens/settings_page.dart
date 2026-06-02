import 'package:flutter/material.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  bool _noiseCancelling = false;
  bool _multiSpeaker = false;
  bool _emotionRecognition = false;
  double _textSize = 18.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                title: const Text('Noise cancelling'),
                subtitle: const Text('Reduce background noise during speech input'),
                value: _noiseCancelling,
                onChanged: (value) {
                  setState(() {
                    _noiseCancelling = value;
                  });
                },
              ),

              const Divider(),

              SwitchListTile(
                title: const Text('Multi-speaker'),
                subtitle: const Text('Identify or separate different speakers'),
                value: _multiSpeaker,
                onChanged: (value) {
                  setState(() {
                    _multiSpeaker = value;
                  });
                },
              ),

              const Divider(),

              SwitchListTile(
                title: const Text('Emotion recognition'),
                subtitle: const Text('Detect emotion from speech'),
                value: _emotionRecognition,
                onChanged: (value) {
                  setState(() {
                    _emotionRecognition = value;
                  });
                },
              ),

              const Divider(),

              const SizedBox(height: 20),

              Text(
                'Text size',
                style: Theme.of(context).textTheme.titleMedium,
              ),

              const SizedBox(height: 8),

              Text(
                'Adjust subtitle text size on the glasses display',
                style: Theme.of(context).textTheme.bodySmall,
              ),

              const SizedBox(height: 16),

              Slider(
                value: _textSize,
                min: 12,
                max: 32,
                divisions: 20,
                label: _textSize.round().toString(),
                onChanged: (value) {
                  setState(() {
                    _textSize = value;
                  });
                },
              ),

              Center(
                child: Text(
                  'Preview text size',
                  style: TextStyle(
                    fontSize: _textSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}