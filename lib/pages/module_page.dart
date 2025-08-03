import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ModulePage extends StatelessWidget {
  const ModulePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 15),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Select a Module",
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[600],
                ),
              ),
              const SizedBox(height: 20),
              _buildModuleButton(
                context,
                "Community Crime Reporting",
                Icons.report_problem,
                () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/ccreporting');
                },
              ),
              const SizedBox(height: 15),
              _buildModuleButton(
                context,
                "Community Service Delivery",
                Icons.build,
                () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/service_home');
                },
              ),
              const SizedBox(height: 15),
              _buildModuleButton(
                context,
                "Community Education",
                Icons.school,
                () {
                  // Handle Community Education click
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModuleButton(
      BuildContext context, String title, IconData icon, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: Colors.blue[600],
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 3,
      ),
      icon: Icon(icon, size: 24),
      label: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
        ),
      ),
    );
  }
}
