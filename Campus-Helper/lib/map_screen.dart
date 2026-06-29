import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class CampusMapScreen extends StatefulWidget {
  const CampusMapScreen({super.key});

  @override
  State<CampusMapScreen> createState() => _CampusMapScreenState();
}

class _CampusMapScreenState extends State<CampusMapScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0F172A)) 
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) => setState(() => _isLoading = true),
          onPageFinished: (url) {
            _applyCampusMapPolish();

            Future.delayed(const Duration(milliseconds: 800), () {
              if (mounted) setState(() => _isLoading = false);
            });
          },
        ),
      )
      ..loadRequest(Uri.parse('https://www.iitkgp.ac.in/campus-map'));
  }

  void _applyCampusMapPolish() {
    _controller.runJavaScript("""
      (function() {
        // 1. Target unwanted elements on the IIT KGP host page
        const clutter = [
          'header', 'footer', '.bread-crumb-section', 
          '.inner-header', '.page-title-section', '.copyright-section'
        ];
        clutter.forEach(selector => {
          let el = document.querySelector(selector);
          if (el) el.style.display = 'none';
        });

        // 2. Locate the Google Map Iframe
        const mapIframe = document.querySelector('iframe');
        if (mapIframe) {
          // Make the map occupy the full screen
          mapIframe.style.position = 'fixed';
          mapIframe.style.top = '0';
          mapIframe.style.left = '0';
          mapIframe.style.width = '100vw';
          mapIframe.style.height = '100vh';
          mapIframe.style.zIndex = '99999';
          mapIframe.style.border = 'none';

          // 3. FORCE SATELLITE VIEW
          // Appending 't=k' or 't=h' to a Google Maps embed URL forces Satellite/Hybrid mode
          let currentSrc = mapIframe.src;
          if (currentSrc && !currentSrc.includes('t=k')) {
            let separator = currentSrc.includes('?') ? '&' : '?';
            mapIframe.src = currentSrc + separator + 't=k';
          }
        }

        // 4. Prevent scrolling of the host page to keep map fixed
        document.body.style.overflow = 'hidden';
      })();
    """);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black26, 
        elevation: 0,
        title: const Text(
          "IIT KGP LIVE MAP",
          style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 16),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () => _controller.reload(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),

          if (_isLoading)
            Container(
              color: isDark ? const Color(0xFF0F172A) : Colors.white,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: Color(0xFF3B82F6),
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "Loading...",
                      style: TextStyle(
                        letterSpacing: 2,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white54 : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}