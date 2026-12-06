enum PasswordStrength { weak, fair, strong }

class PasswordStrengthResult {
  final int score; // 0-4
  final PasswordStrength level;
  final String label;

  const PasswordStrengthResult(this.score, this.level, this.label);
}

PasswordStrengthResult evaluatePasswordStrength(String password) {
  var score = 0;
  if (password.length >= 8) score++;
  if (RegExp(r'[A-Z]').hasMatch(password) && RegExp(r'[a-z]').hasMatch(password)) score++;
  if (RegExp(r'[0-9]').hasMatch(password)) score++;
  if (RegExp(r'[!@#$%^&*(),.?":{}|<>_\-\[\]/\\]').hasMatch(password)) score++;

  if (password.isEmpty) return const PasswordStrengthResult(0, PasswordStrength.weak, '');
  if (score <= 1) return PasswordStrengthResult(score, PasswordStrength.weak, 'Weak');
  if (score <= 2) return PasswordStrengthResult(score, PasswordStrength.fair, 'Fair');
  return PasswordStrengthResult(score, PasswordStrength.strong, 'Strong');
}
