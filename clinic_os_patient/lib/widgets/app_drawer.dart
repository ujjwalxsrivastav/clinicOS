import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/favorites_screen.dart';
import '../screens/home_screen.dart';
import '../screens/order_history_screen.dart';

/// Navigation drawer for the app
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          DrawerHeader(
            decoration: BoxDecoration(color: Theme.of(context).primaryColor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 40, color: Colors.blue),
                ),
                const SizedBox(height: 8),
                Text(
                  'ClinicOS Patient',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: Text('Home', style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.favorite),
            title: Text('Favorite Doctors', style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => const FavoritesScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: Text('Appointment History', style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed('/appointment-history');
            },
          ),
          ListTile(
            leading: const Icon(Icons.shopping_bag),
            title: Text('Order History', style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const OrderHistoryScreen(),
                ),
              );
            },
          ),
          const Divider(),
          // TODO: Add more navigation items as needed
        ],
      ),
    );
  }
}
