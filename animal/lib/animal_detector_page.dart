import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'dart:convert';

class AnimalDetectorPage extends StatefulWidget {
  const AnimalDetectorPage({super.key});

  @override
  State<AnimalDetectorPage> createState() => _AnimalDetectorPageState();
}

class _AnimalDetectorPageState extends State<AnimalDetectorPage> {
  File? _image;
  final ImagePicker _picker = ImagePicker();
  String _result = '';
  bool _isLoading = false;

  // Replace with your Google Cloud Vision API key
  static const String apiKey = 'AIzaSyCPuFJeb9QsG2pbte67t5asRD62TMO904o';
  static const String apiUrl = 'https://vision.googleapis.com/v1/images:annotate?key=$apiKey';

  Future<void> _getImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
        _result = '';
        _isLoading = true;
      });
      await _detectAnimal();
    }
  }

  Future<void> _detectAnimal() async {
    try {
      final bytes = await _image!.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'requests': [
            {
              'image': {'content': base64Image},
              'features': [
                {
                  'type': 'LABEL_DETECTION',
                  'maxResults': 10,
                },
                {
                  'type': 'OBJECT_LOCALIZATION',
                  'maxResults': 10,
                }
              ],
            }
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final labels = data['responses'][0]['labelAnnotations'] as List;
        final objects = data['responses'][0]['localizedObjectAnnotations'] as List? ?? [];
        
        // Combine and filter for animal-related labels
        final Set<String> detectedAnimals = {};
        
        // Process regular labels
        for (var label in labels) {
          final description = label['description'].toString().toLowerCase();
          final confidence = label['score'] as double;
          
          // Check against a more comprehensive list of animal indicators
          if (description.contains('animal') || 
              description.contains('pet') || 
              description.contains('wildlife') ||
              description.contains('mammal') ||
              description.contains('bird') ||
              description.contains('reptile') ||
              description.contains('fish') ||
              description.contains('amphibian') ||
              description.contains('insect') ||
              _isSpecificAnimal(description)) {
            detectedAnimals.add('${label['description']} (${(confidence * 100).toStringAsFixed(1)}%)');
          }
        }

        // Process object detection results
        for (var object in objects) {
          final name = object['name'].toString().toLowerCase();
          final confidence = object['score'] as double;
          
          if (_isSpecificAnimal(name)) {
            detectedAnimals.add('${object['name']} (${(confidence * 100).toStringAsFixed(1)}%)');
          }
        }

        setState(() {
          if (detectedAnimals.isNotEmpty) {
            _result = 'Detected Animals:\n\n' + detectedAnimals.join('\n');
          } else {
            _result = 'No animals detected in this image. Try another photo!';
          }
          _isLoading = false;
        });
      } else {
        setState(() {
          _result = 'Error: Failed to analyze image. Please try again.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _result = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  bool _isSpecificAnimal(String text) {
    // Common animal categories and specific animals
    final animalKeywords = {
      // Mammals
      'dog', 'cat', 'lion', 'tiger', 'elephant', 'bear', 'wolf', 'fox', 'deer',
      'horse', 'cow', 'pig', 'sheep', 'goat', 'rabbit', 'monkey', 'gorilla',
      'kangaroo', 'koala', 'panda', 'zebra', 'giraffe', 'hippopotamus', 'rhinoceros',
      
      // Birds
      'bird', 'eagle', 'hawk', 'owl', 'parrot', 'penguin', 'chicken', 'duck',
      'goose', 'peacock', 'swan', 'pigeon', 'crow', 'sparrow',
      
      // Reptiles
      'snake', 'lizard', 'turtle', 'crocodile', 'alligator', 'iguana', 'gecko',
      
      // Fish
      'fish', 'shark', 'dolphin', 'whale', 'octopus', 'squid', 'jellyfish',
      
      // Insects
      'butterfly', 'bee', 'ant', 'spider', 'scorpion', 'beetle', 'grasshopper',
      'cricket', 'ladybug', 'dragonfly',
      
      // Amphibians
      'frog', 'toad', 'salamander', 'newt',
      
      // Other
      'hamster', 'guinea pig', 'mouse', 'rat', 'ferret', 'hedgehog'
    };

    return animalKeywords.any((animal) => text.contains(animal));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Animal Detector'),
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_image != null)
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Image.file(_image!),
              ),
            )
          else
            const Expanded(
              child: Center(
                child: Text('No image selected'),
              ),
            ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          if (_result.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                _result,
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _getImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Take Photo'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _getImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Choose from Gallery'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 