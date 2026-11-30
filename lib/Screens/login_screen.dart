import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController phoneController = TextEditingController(
    text: "98765 43210",
  );

  final TextEditingController pinController = TextEditingController(
    text: "123456",
  );

  bool obscurePin = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F8),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // -----------------------------
              // TOP HEADER
              // -----------------------------
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(32, 32, 32, 48),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF181818), Color(0xFF202020)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2867E8),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.diamond_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),

                    const SizedBox(height: 25),

                    // Welcome
                    const Text(
                      "Welcome back",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      "Sign in to your SilverFlow workshop",
                      style: TextStyle(
                        color: Color(0xFF929292),
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              // -----------------------------
              // LOGIN AREA
              // -----------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                child: Column(
                  children: [
                    // Login Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(24, 25, 24, 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFE1E3E7)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 3,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // PHONE NUMBER
                          const Text(
                            "PHONE NUMBER",
                            style: TextStyle(
                              color: Color(0xFF687080),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.7,
                            ),
                          ),

                          const SizedBox(height: 9),

                          Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F2F4),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Row(
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(left: 16),
                                  child: Text(
                                    "+91",
                                    style: TextStyle(
                                      color: Color(0xFF252525),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),

                                Container(
                                  height: 22,
                                  width: 1,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  color: const Color(0xFFD9DADF),
                                ),

                                Expanded(
                                  child: TextField(
                                    controller: phoneController,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF697386),
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 22),

                          // PIN
                          const Text(
                            "PIN",
                            style: TextStyle(
                              color: Color(0xFF687080),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.7,
                            ),
                          ),

                          const SizedBox(height: 9),

                          Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F2F4),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: TextField(
                              controller: pinController,
                              obscureText: obscurePin,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      obscurePin = !obscurePin;
                                    });
                                  },
                                  icon: Icon(
                                    obscurePin
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                    color: const Color(0xFF6D7686),
                                  ),
                                ),
                              ),
                              style: const TextStyle(
                                color: Color(0xFF697386),
                                fontSize: 14,
                                letterSpacing: 3,
                              ),
                            ),
                          ),

                          // Forgot PIN
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 15),
                              child: GestureDetector(
                                onTap: () {
                                  // TODO: Forgot PIN
                                },
                                child: const Text(
                                  "Forgot PIN?",
                                  style: TextStyle(
                                    color: Color(0xFF2463E9),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 27),

                          // SIGN IN BUTTON
                          SizedBox(
                            width: double.infinity,
                            height: 53,
                            child: ElevatedButton(
                              onPressed: () {
                                // TODO: Login API
                                debugPrint("Phone: ${phoneController.text}");
                                debugPrint("PIN: ${pinController.text}");
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF191919),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text(
                                "Sign In",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // -----------------------------
                    // CONTACT ADMIN
                    // -----------------------------
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          color: Color(0xFF747C8C),
                          fontSize: 13,
                        ),
                        children: [
                          const TextSpan(text: "New to SilverFlow? "),
                          WidgetSpan(
                            child: GestureDetector(
                              onTap: () {
                                // TODO: Contact admin
                              },
                              child: const Text(
                                "Contact your admin",
                                style: TextStyle(
                                  color: Color(0xFF2463E9),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
