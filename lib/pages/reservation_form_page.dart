import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class ReservationFormPage extends StatefulWidget {
  final Map<String, dynamic>? reservation;

  const ReservationFormPage({super.key, this.reservation});

  @override
  State<ReservationFormPage> createState() => _ReservationFormPageState();
}

class _ReservationFormPageState extends State<ReservationFormPage> {
  final _formKey = GlobalKey<FormState>();

  String _name = '';
  String _phone = '';
  int _people = 1;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _notes = '';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final r = widget.reservation;
    if (r != null) {
      // Réservation existante → préremplir uniquement les champs modifiables
      _people = int.tryParse(r['personnes']?.toString() ?? '1') ?? 1;

      final dateStr = r['date'];
      if (dateStr != null) _selectedDate = DateTime.tryParse(dateStr);

      final timeStr = r['heure'];
      if (timeStr != null) {
        final parts = timeStr.split(':');
        if (parts.length >= 2) {
          final h = int.tryParse(parts[0]) ?? 0;
          final m = int.tryParse(parts[1]) ?? 0;
          _selectedTime = TimeOfDay(hour: h, minute: m);
        }
      }

      _notes = r['notes'] ?? '';
      _name = r['username'] ?? ''; // conserver le nom existant
      _phone = r['phone'] ?? ''; // conserver le téléphone existant
    } else {
      // Nouvelle réservation → pré-remplir depuis Firestore pour l'utilisateur actuel
      _fetchUserInfo();
    }
  }

  Future<void> _fetchUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists) {
        setState(() {
          _name = doc['username']?.toString() ?? '';
          _phone = doc['phone']?.toString() ?? '';
        });
      }
    }
  }

  Future<void> _pickDate() async {
    DateTime now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      locale: const Locale("fr", "FR"),
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    const int minHour = 8;
    const int maxHour = 20;
    int selectedHour = _selectedTime?.hour ?? minHour;
    int selectedMinute = _selectedTime?.minute ?? 0;

    if (selectedHour < minHour) selectedHour = minHour;
    if (selectedHour > maxHour) selectedHour = maxHour;
    selectedMinute = (selectedMinute ~/ 5) * 5;

    await showModalBottomSheet(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            String formattedTime() =>
                "${selectedHour.toString().padLeft(2, '0')}:${selectedMinute.toString().padLeft(2, '0')}";
            return Container(
              height: 350,
              color: Colors.white,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Text(
                      formattedTime(),
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoPicker(
                            scrollController: FixedExtentScrollController(
                              initialItem: selectedHour - minHour,
                            ),
                            itemExtent: 40,
                            onSelectedItemChanged: (index) {
                              setModalState(() {
                                selectedHour = index + minHour;
                              });
                            },
                            children: List.generate(
                              maxHour - minHour + 1,
                              (index) => Center(
                                child: Text(
                                  (index + minHour).toString().padLeft(2, '0'),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: CupertinoPicker(
                            scrollController: FixedExtentScrollController(
                              initialItem: selectedMinute ~/ 5,
                            ),
                            itemExtent: 40,
                            onSelectedItemChanged: (index) {
                              setModalState(() {
                                selectedMinute = index * 5;
                              });
                            },
                            children: List.generate(
                              12,
                              (index) => Center(
                                child: Text(
                                  (index * 5).toString().padLeft(2, '0'),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 45.0),
                    child: SizedBox(
                      width: 150,
                      height: 40,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _selectedTime = TimeOfDay(
                              hour: selectedHour,
                              minute: selectedMinute,
                            );
                          });
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            239,
                            154,
                            12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: const Text(
                          "Valider",
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez choisir la date et l'heure")),
      );
      return;
    }

    final now = DateTime.now();
    final selectedDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
    if (selectedDateTime.isBefore(now)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Impossible de choisir une heure passée !"),
        ),
      );
      return;
    }

    _formKey.currentState!.save();
    setState(() => _loading = true);

    try {
      final reservationData = {
        'personnes': _people,
        'date': DateFormat('yyyy-MM-dd').format(_selectedDate!),
        'heure':
            '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}',
        'notes': _notes,
      };

      if (widget.reservation == null) {
        // Nouvelle réservation → ajouter username, phone et userId
        final user = FirebaseAuth.instance.currentUser;
        reservationData['username'] = _name;
        reservationData['phone'] = _phone;
        reservationData['userId'] = user!.uid;
        reservationData['createdAt'] = FieldValue.serverTimestamp();

        await FirebaseFirestore.instance
            .collection('reservations')
            .add(reservationData);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Réservation enregistrée ✅")),
        );
      } else {
        // Modification d'une réservation existante → ne jamais changer username et phone
        reservationData['updatedAt'] = FieldValue.serverTimestamp();

        await FirebaseFirestore.instance
            .collection('reservations')
            .doc(widget.reservation!['id'])
            .update(reservationData);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Réservation mise à jour ✅")),
        );
      }

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur lors de l'enregistrement: $e")),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.reservation == null
                ? "Nouvelle Réservation"
                : "Modifier Réservation",
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          backgroundColor: const Color.fromARGB(255, 239, 154, 12),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  value: _people,
                  decoration: const InputDecoration(
                    labelText: "Personnes",
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.teal, width: 2),
                    ),
                  ),
                  items: List.generate(22, (index) => index + 1)
                      .map(
                        (guestCount) => DropdownMenuItem(
                          value: guestCount,
                          child: Text("$guestCount"),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _people = value!),
                ),
                const SizedBox(height: 30),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _pickDate,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            200,
                            200,
                            200,
                          ),
                        ),
                        child: Text(
                          _selectedDate == null
                              ? "Choisir la date"
                              : DateFormat.yMMMMd(
                                  "fr_FR",
                                ).format(_selectedDate!),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _pickTime,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            200,
                            200,
                            200,
                          ),
                        ),
                        child: Text(
                          _selectedTime == null
                              ? "Choisir l'heure"
                              : "${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}",
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: _notes,
                  decoration: const InputDecoration(
                    labelText: "Notes (optionnel)",
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.teal),
                    ),
                  ),
                  maxLines: 3,
                  onSaved: (value) => _notes = value ?? '',
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(
                              255,
                              239,
                              154,
                              12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: Text(
                            widget.reservation == null
                                ? "Confirmer"
                                : "Mettre à jour",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
