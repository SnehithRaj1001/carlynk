import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../models/car_listing_model.dart';
import '../../providers/listing_providers.dart';
import '../../services/vin_service.dart';
import '../../widgets/map_picker.dart';

class AddListingWizard extends ConsumerStatefulWidget {
  const AddListingWizard({super.key});

  @override
  ConsumerState<AddListingWizard> createState() => _AddListingWizardState();
}

class _AddListingWizardState extends ConsumerState<AddListingWizard> {
  final _formKey = GlobalKey<FormState>();
  final _makeController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _priceController = TextEditingController();
  final _mileageController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _vinController = TextEditingController();
  final _picker = ImagePicker();

  int _currentStep = 0;
  bool _isSubmitting = false;
  bool _isDetectingLocation = false;
  bool _requestedLocationPermission = false;
  bool _isPremium = false;
  bool _isCheckingVin = false;
  String? _vinStatusMessage;
  bool _vinIsValid = false;
  Map<String, String> _vinDetails = const {};
  LatLng? _selectedLocation;
  final List<_PickedImage> _images = [];

  @override
  void dispose() {
    _makeController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _priceController.dispose();
    _mileageController.dispose();
    _descriptionController.dispose();
    _vinController.dispose();
    super.dispose();
  }

  Future<void> _checkVin() async {
    final vin = _vinController.text.trim();
    if (vin.isEmpty) {
      setState(() {
        _vinIsValid = false;
        _vinStatusMessage = 'Enter a VIN to check.';
        _vinDetails = const {};
      });
      return;
    }

    setState(() {
      _isCheckingVin = true;
      _vinStatusMessage = 'Checking VIN...';
      _vinDetails = const {};
    });

    final result = await VinService.checkVin(vin);

    setState(() {
      _vinIsValid = result.isValid;
      _vinStatusMessage = result.message;
      _vinDetails = result.details;
      if (result.make != null && result.make!.isNotEmpty) {
        _makeController.text = result.make!;
      }
      if (result.model != null && result.model!.isNotEmpty) {
        _modelController.text = result.model!;
      }
      if (result.year != null) {
        _yearController.text = result.year.toString();
      }
      _isCheckingVin = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  bool _validateStep(int step) {
    if (step == 0) {
      final form = _formKey.currentState;
      if (form == null || !form.validate()) {
        _showMessage('Please fill in all required details.');
        return false;
      }

      if (_vinController.text.trim().isNotEmpty && !_vinIsValid) {
        _showMessage('Please verify the VIN before continuing.');
        return false;
      }
    }

    if (step == 1 && _selectedLocation == null) {
      _showMessage('Please choose a location on the map.');
      return false;
    }

    if (step == 2 && _images.isEmpty) {
      _showMessage('Please add at least one car photo.');
      return false;
    }

    return true;
  }

  Future<void> _nextStep() async {
    if (!_validateStep(_currentStep)) {
      return;
    }
    if (_currentStep == 0) {
      await _ensureLocationPermission();
    }
    setState(() => _currentStep += 1);
  }

  void _previousStep() {
    if (_currentStep == 0) {
      return;
    }
    setState(() => _currentStep -= 1);
  }

  Future<bool> _ensureLocationPermission() async {
    if (!_requestedLocationPermission) {
      _requestedLocationPermission = true;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showMessage('Turn on location services to use the map.');
      await Geolocator.openLocationSettings();
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      _showMessage('Location permission is required to use the map.');
      return false;
    }
    if (permission == LocationPermission.deniedForever) {
      _showMessage('Enable location permission in settings.');
      await Geolocator.openAppSettings();
      return false;
    }

    return true;
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isDetectingLocation = true);
    try {
      final hasPermission = await _ensureLocationPermission();
      if (!hasPermission) {
        return;
      }

      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        setState(() {
          _selectedLocation = LatLng(lastKnown.latitude, lastKnown.longitude);
        });
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (!mounted) {
        return;
      }
      setState(
        () => _selectedLocation = LatLng(position.latitude, position.longitude),
      );
    } catch (error) {
      if (_selectedLocation == null) {
        _showMessage('Unable to get current location.');
      }
    } finally {
      if (mounted) {
        setState(() => _isDetectingLocation = false);
      }
    }
  }

  Future<void> _pickImages() async {
    final picked = await _picker.pickMultiImage(imageQuality: 85);
    if (!mounted) {
      return;
    }
    if (picked.isEmpty) {
      return;
    }

    final added = <_PickedImage>[];
    for (final file in picked) {
      final bytes = await file.readAsBytes();
      added.add(_PickedImage(file: file, bytes: bytes));
    }

    if (!mounted) {
      return;
    }
    setState(() => _images.addAll(added));
  }

  Future<void> _captureImage() async {
    final captured = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (!mounted) {
      return;
    }
    if (captured == null) {
      return;
    }

    final bytes = await captured.readAsBytes();
    if (!mounted) {
      return;
    }
    setState(() => _images.add(_PickedImage(file: captured, bytes: bytes)));
  }

  Future<void> _clearAllPhotos() async {
    if (_images.isEmpty) {
      return;
    }

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove all photos?'),
        content: const Text('This will remove all selected photos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (shouldClear == true && mounted) {
      setState(() => _images.clear());
    }
  }

  void _openPreview(_PickedImage image) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.memory(image.bytes, fit: BoxFit.contain),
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
      ),
    );
  }

  Future<void> _submitListing() async {
    if (!_validateStep(0)) {
      setState(() => _currentStep = 0);
      return;
    }
    if (!_validateStep(1)) {
      setState(() => _currentStep = 1);
      return;
    }
    if (!_validateStep(2)) {
      setState(() => _currentStep = 2);
      return;
    }

    final year = int.tryParse(_yearController.text.trim());
    final price = double.tryParse(_priceController.text.trim());
    final mileage = int.tryParse(_mileageController.text.trim());
    final location = _selectedLocation;

    if (year == null || price == null || mileage == null || location == null) {
      _showMessage('Please check your listing details.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final listing = CarListingModel(
        id: '',
        sellerId: '',
        make: _makeController.text.trim(),
        model: _modelController.text.trim(),
        year: year,
        price: price,
        mileage: mileage,
        description: _descriptionController.text.trim(),
        vin: _vinController.text.trim().isEmpty ? null : _vinController.text.trim().toUpperCase(),
        vinDetails: _vinDetails,
        features: const [],
        images: const [],
        status: 'active',
        locationLat: location.latitude,
        locationLng: location.longitude,
        isPremium: _isPremium,
        createdAt: DateTime.now(),
      );

      await ref
          .read(listingServiceProvider)
          .createListing(
            listing: listing,
            images: _images.map((image) => image.file).toList(),
          );

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing published successfully.')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      _showMessage('Failed to publish listing. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fallbackLocation = _selectedLocation ?? const LatLng(0, 0);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Create Listing', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(color: Theme.of(context).dividerColor, height: 1)),
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(primary: const Color(0xFF6C63FF)),
        ),
        child: Stepper(
        currentStep: _currentStep,
        onStepContinue: _isSubmitting
            ? null
            : _currentStep == 3
            ? _submitListing
            : _nextStep,
        onStepCancel: _isSubmitting ? null : _previousStep,
        controlsBuilder: (context, details) {
          final isLast = _currentStep == 3;
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(
            children: [
              ElevatedButton(
                onPressed: details.onStepContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(isLast ? 'Publish' : 'Next', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 12),
              if (_currentStep > 0)
                TextButton(
                  onPressed: details.onStepCancel,
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).hintColor),
                  child: const Text('Back'),
                ),
            ],
          ));
        },
        steps: [
          Step(
            title: const Text('Details'),
            isActive: _currentStep >= 0,
            content: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _makeController,
                    decoration: const InputDecoration(labelText: 'Make'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Make is required.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _modelController,
                    decoration: const InputDecoration(labelText: 'Model'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Model is required.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _yearController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Year'),
                    validator: (value) {
                      final year = int.tryParse(value ?? '');
                      if (year == null || year < 1900) {
                        return 'Enter a valid year.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Price'),
                    validator: (value) {
                      final price = double.tryParse(value ?? '');
                      if (price == null || price <= 0) {
                        return 'Enter a valid price.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _mileageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Mileage'),
                    validator: (value) {
                      final mileage = int.tryParse(value ?? '');
                      if (mileage == null || mileage < 0) {
                        return 'Enter valid mileage.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Description'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Description is required.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _vinController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'VIN (optional)',
                      suffixIcon: TextButton(
                        onPressed: _isCheckingVin ? null : _checkVin,
                        child: Text(_isCheckingVin ? 'Checking...' : 'Check VIN'),
                      ),
                    ),
                    onChanged: (_) {
                      if (_vinStatusMessage != null) {
                        setState(() {
                          _vinStatusMessage = null;
                          _vinIsValid = false;
                          _isCheckingVin = false;
                        });
                      }
                    },
                  ),
                  if (_vinStatusMessage != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _vinStatusMessage!,
                        style: TextStyle(
                          color: _vinIsValid ? const Color(0xFF00C97A) : const Color(0xFFFF4D6D),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: _isPremium,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mark as premium listing'),
                    subtitle: const Text(
                      'Premium listings appear in featured cars on home.',
                    ),
                    onChanged: (value) => setState(() => _isPremium = value),
                  ),
                ],
              ),
            ),
          ),
          Step(
            title: const Text('Location'),
            isActive: _currentStep >= 1,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MapPicker(
                  selected: fallbackLocation,
                  onChanged: (point) =>
                      setState(() => _selectedLocation = point),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isDetectingLocation
                          ? null
                          : _useCurrentLocation,
                      icon: const Icon(Icons.my_location),
                      label: Text(
                        _isDetectingLocation
                            ? 'Locating...'
                            : 'Use current location',
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (_selectedLocation != null)
                      Expanded(
                        child: Text(
                          'Lat: ${_selectedLocation!.latitude.toStringAsFixed(4)}, '
                          'Lng: ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Tap the map to fine-tune the pin.'),
              ],
            ),
          ),
          Step(
            title: const Text('Photos'),
            isActive: _currentStep >= 2,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickImages,
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Gallery'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _captureImage,
                      icon: const Icon(Icons.photo_camera),
                      label: const Text('Camera'),
                    ),
                    TextButton.icon(
                      onPressed: _images.isEmpty ? null : _clearAllPhotos,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove all'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_images.isEmpty) const Text('No photos selected yet.'),
                if (_images.isNotEmpty)
                  Text('Selected: ${_images.length} (tap a photo to preview)'),
                if (_images.isNotEmpty)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: _images.length,
                    itemBuilder: (context, index) {
                      final image = _images[index];
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: GestureDetector(
                              onTap: () => _openPreview(image),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  image.bytes,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 4,
                            top: 4,
                            child: InkWell(
                              onTap: () =>
                                  setState(() => _images.removeAt(index)),
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.black54,
                                child: Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
          Step(
            title: const Text('Review'),
            isActive: _currentStep >= 3,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_makeController.text} ${_modelController.text}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text('Year: ${_yearController.text}'),
                Text('Price: ${_priceController.text}'),
                Text('Mileage: ${_mileageController.text}'),
                Text(
                  'VIN: ${_vinController.text.trim().isEmpty ? 'Not provided' : _vinController.text.trim().toUpperCase()}',
                ),
                Text(
                  'VIN Check: ${_vinController.text.trim().isEmpty ? 'Skipped' : (_vinIsValid ? 'Valid' : 'Invalid')}',
                ),
                if (_vinDetails.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Decoded VIN details',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _vinDetails.entries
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
                Text('Premium: ${_isPremium ? 'Yes' : 'No'}'),
                const SizedBox(height: 8),
                Text('Photos: ${_images.length} selected'),
                const SizedBox(height: 8),
                Text(
                  _selectedLocation == null
                      ? 'Location not set'
                      : 'Location: ${_selectedLocation!.latitude.toStringAsFixed(4)}, '
                            '${_selectedLocation!.longitude.toStringAsFixed(4)}',
                ),
                const SizedBox(height: 8),
                Text(_descriptionController.text),
              ],
            ),
          ),
        ],
      )),
    );
  }
}

class _PickedImage {
  const _PickedImage({required this.file, required this.bytes});

  final XFile file;
  final Uint8List bytes;
}
