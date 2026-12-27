import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/validators.dart';
import '../../components/busy_button.dart';
import '../../components/feedback.dart';
import '../../services/session_service.dart';
import 'auth_scaffold.dart';

/// Name and email, asked once after the first sign-in and editable later from
/// the profile tab.
class ProfileFormView extends StatefulWidget {
  const ProfileFormView({super.key, required this.isNew});

  final bool isNew;

  @override
  State<ProfileFormView> createState() => _ProfileFormViewState();
}

class _ProfileFormViewState extends State<ProfileFormView> {
  final _session = Get.find<SessionService>();
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: _session.user.value?.name);
  late final _email = TextEditingController(text: _session.user.value?.email);
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final save = widget.isNew ? _session.createProfile : _session.updateProfile;
    final saved = await guarded(
      () => save(name: _name.text.trim(), email: _email.text.trim()),
      failure: 'Could not save your details. Please try again.',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved && !widget.isNew) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) =>
      widget.isNew
          ? AuthScaffold(
            title: 'One last thing',
            subtitle: 'Tell us who the groceries are for',
            action: TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: _session.signOut,
              child: const Text('Sign out'),
            ),
            child: _buildForm(),
          )
          : Scaffold(
            appBar: AppBar(title: const Text('Edit profile')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _buildForm(),
              ),
            ),
          );

  Widget _buildForm() => Form(
    key: _form,
    child: Column(
      children: [
        TextFormField(
          controller: _name,
          autofillHints: const [AutofillHints.name],
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Full name'),
          validator: (v) => Validators.required(v, 'Name'),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _email,
          autofillHints: const [AutofillHints.email],
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
          validator: Validators.email,
        ),
        const SizedBox(height: 24),
        BusyButton(
          label: widget.isNew ? 'Start shopping' : 'Save',
          busy: _busy,
          onPressed: _save,
        ),
      ],
    ),
  );
}
