import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
void main() {
  runApp(const SinavTakipApp());
}

class SinavTakipApp extends StatelessWidget {
  const SinavTakipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sınav ve Ders Takip',
      theme: ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
   seedColor: const Color(0xFF9C00E6),
    brightness: Brightness.light,
  ),
  scaffoldBackgroundColor: const Color(0xFFF8F9FF),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF5B5FEF),
    foregroundColor: Colors.white,
    centerTitle: false,
    elevation: 0,
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF5B5FEF),
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 14,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  ),
),
      home: const AnaSayfa(),
    );
  }
}

class Sinav {
  final String ders;
  final String ad;
  final DateTime tarih;
  double? not;

  Sinav({
    required this.ders,
    required this.ad,
    required this.tarih,
    this.not,
  });
}

class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});

  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  int seciliSayfa = 0;
  final List<String> dersler = [];
  final List<Sinav> sinavlar = [];
  final Map<String, int> calismaSureleri = {};
  final List<Map<String, dynamic>> calismaPlanlari = [];
@override
  void initState() {
    super.initState();
    verileriYukle();
  }

  Future<void> verileriYukle() async {
    final prefs = await SharedPreferences.getInstance();

    final kayitliDersler =
        prefs.getStringList('dersler') ?? [];

    final kayitliSinavlar =
        prefs.getString('sinavlar') ?? '[]';

    final List<dynamic> sinavListesi =
        jsonDecode(kayitliSinavlar);
final kayitliPlanlar =
    prefs.getString('calismaPlanlari') ?? '[]';

final List<dynamic> planListesi =
    jsonDecode(kayitliPlanlar);
    if (!mounted) return;

    setState(() {
      dersler
        ..clear()
        ..addAll(kayitliDersler);

      sinavlar
        ..clear()
        ..addAll(
          sinavListesi.map(
            (item) => Sinav(
  ders: item['ders'],
  ad: item['ad'],
  tarih: DateTime.parse(item['tarih']),
  not: (item['not'] as num?)?.toDouble(),
),
          ),
        );

      sinavlar.sort(
        (a, b) => a.tarih.compareTo(b.tarih),
      );
      calismaPlanlari
  ..clear()
  ..addAll(
    planListesi.map(
      (item) => Map<String, dynamic>.from(item as Map),
    ),
  );
    });
  }
  double? ortalamaHesapla(String ders) {
  double? vize;
  double? finalNotu;

  for (final sinav in sinavlar) {
    if (sinav.ders != ders || sinav.not == null) {
      continue;
    }

    final ad = sinav.ad.trim().toLowerCase();

    if (ad == 'vize') {
      vize = sinav.not;
    } else if (ad == 'final') {
      finalNotu = sinav.not;
    }
  }

  if (vize == null || finalNotu == null) {
    return null;
  }

  return vize * 0.4 + finalNotu * 0.6;
}
Future<void> sinavNotuGir(Sinav sinav) async {
  final controller = TextEditingController(
    text: sinav.not?.toString() ?? '',
  );

  final yeniNot = await showDialog<double>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('${sinav.ders} - ${sinav.ad}'),
      content: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        decoration: const InputDecoration(
          labelText: 'Sınav Notu (0-100)',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: () {
            final not = double.tryParse(
              controller.text.trim().replaceAll(',', '.'),
            );

            if (not == null || not < 0 || not > 100) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('0 ile 100 arasında not giriniz.'),
                ),
              );
              return;
            }

            Navigator.pop(context, not);
          },
          child: const Text('Kaydet'),
        ),
      ],
    ),
  );

  controller.dispose();

  if (yeniNot == null || !mounted) return;

  setState(() {
    sinav.not = yeniNot;
  });

  await verileriKaydet();
}
  Future<void> verileriKaydet() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList('dersler', dersler);

  final sinavListesi = sinavlar.map((sinav) {
  return {
    'ders': sinav.ders,
    'ad': sinav.ad,
    'tarih': sinav.tarih.toIso8601String(),
    'not': sinav.not,
  };
}).toList();

    await prefs.setString(
      'sinavlar',
      jsonEncode(sinavListesi),
    );
    await prefs.setString(
  'calismaPlanlari',
  jsonEncode(calismaPlanlari),
);
  }
  Future<void> calismaDuzenle(
    Map<String, dynamic> plan) async {
  if (dersler.isEmpty) return;

  String secilenDers = plan['ders'].toString();
  if (!dersler.contains(secilenDers)) {
    secilenDers = dersler.first;
  }

  final sureController = TextEditingController(
    text: plan['sure'].toString(),
  );

  await showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Çalışma Planını Düzenle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: secilenDers,
              decoration: const InputDecoration(
                labelText: 'Ders Seç',
              ),
              items: dersler.toSet().map((ders) {
                return DropdownMenuItem(
                  value: ders,
                  child: Text(ders),
                );
              }).toList(),
              onChanged: (deger) {
                if (deger != null) {
                  setDialogState(() {
                    secilenDers = deger;
                  });
                }
              },
            ),
            TextField(
              controller: sureController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Süre (dakika)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final sure = int.tryParse(
                sureController.text.trim(),
              );

              if (sure == null || sure <= 0) return;

              setState(() {
                plan['ders'] = secilenDers;
                plan['sure'] = sure;
              });

              await verileriKaydet();

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ),
  );

  sureController.dispose();
}
  Future<void> calismaEkle() async {
  if (dersler.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Önce bir ders eklemelisin.'),
      ),
    );
    return;
  }

  String secilenDers = dersler.first;
  final sureController = TextEditingController();

  await showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Çalışma Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue:secilenDers,
              decoration: const InputDecoration(
                labelText: 'Ders Seç',
              ),
              items: dersler.toSet().map((ders) {
                return DropdownMenuItem(
                  value: ders,
                  child: Text(ders),
                );
              }).toList(),
              onChanged: (deger) {
                if (deger != null) {
                  setDialogState(() {
                    secilenDers = deger;
                  });
                }
              },
            ),
            TextField(
              controller: sureController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Çalışma süresi (dakika)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final sure = int.tryParse(
                sureController.text.trim(),
              );

              if (sure == null || sure <= 0) return;

              setState(() {
                calismaPlanlari.add({
                  'ders': secilenDers,
                  'sure': sure,
                  'tarih': DateTime.now().toIso8601String(),
                  'tamamlandi': false,
                });
              });

              await verileriKaydet();

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    ),
  );

  sureController.dispose();
}
Future<void> dersDuzenle(String eskiDers) async {
  final controller = TextEditingController(text: eskiDers);

  await showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Dersi Düzenle'),
      content: TextField(
        controller: controller,
        decoration: const InputDecoration(
          labelText: 'Ders Adı',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: () {
            final yeniDers = controller.text.trim();

            if (yeniDers.isEmpty ||
                (yeniDers != eskiDers &&
                    dersler.contains(yeniDers))) {
              return;
            }

            setState(() {
              final index = dersler.indexOf(eskiDers);
              if (index != -1) {
                dersler[index] = yeniDers;
              }

              for (final plan in calismaPlanlari) {
                if (plan['ders'] == eskiDers) {
                  plan['ders'] = yeniDers;
                }
              }
            });

            verileriKaydet();
            Navigator.pop(dialogContext);
          },
          child: const Text('Kaydet'),
        ),
      ],
    ),
  );

  controller.dispose();
}
  Future<void> dersEkle() async {
    final controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Yeni Ders Ekle'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Ders Adı',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              final ad = controller.text.trim();

              if (ad.isNotEmpty) {
                setState(() {
                  dersler.add(ad);
                });
                verileriKaydet();
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );

    controller.dispose();
  }
Future<void> sinavDuzenle(Sinav sinav) async {
  final controller = TextEditingController(text: sinav.ad);
  String secilenDers = sinav.ders;
  DateTime secilenTarih = sinav.tarih;

  if (!dersler.contains(secilenDers)) {
    controller.dispose();
    return;
  }

  await showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) {
        return AlertDialog(
          title: const Text('Sınavı Düzenle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: secilenDers,
                decoration: const InputDecoration(
                  labelText: 'Ders Seç',
                ),
                items: dersler.map((ders) {
                  return DropdownMenuItem(
                    value: ders,
                    child: Text(ders),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() {
                      secilenDers = value;
                    });
                  }
                },
              ),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Sınav Adı',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_month),
                label: Text(tarihYaz(secilenTarih)),
                onPressed: () async {
                  final tarih = await showDatePicker(
                    context: dialogContext,
                    initialDate: secilenTarih,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );

                  if (tarih != null) {
                    setDialogState(() {
                      secilenTarih = tarih;
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final yeniAd = controller.text.trim();
                if (yeniAd.isEmpty) return;

                setState(() {
                  final index = sinavlar.indexOf(sinav);
                  if (index != -1) {
                    sinavlar[index] = Sinav(
                      ders: secilenDers,
                      ad: yeniAd,
                      tarih: secilenTarih,
                      not: sinav.not,
                    );
                    sinavlar.sort(
                      (a, b) => a.tarih.compareTo(b.tarih),
                    );
                  }
                });

                await verileriKaydet();
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    ),
  );

  controller.dispose();
}
  Future<void> sinavEkle() async {
    if (dersler.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Önce bir ders eklemelisin!'),
        ),
      );
      return;
    }

    final controller = TextEditingController();
    String secilenDers = dersler.first;
    DateTime? secilenTarih;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Yeni Sınav Ekle'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: secilenDers,
                  decoration: const InputDecoration(
                    labelText: 'Ders Seç',
                  ),
                  items: dersler.map((ders) {
                    return DropdownMenuItem(
                      value: ders,
                      child: Text(ders),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() {
                        secilenDers = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: 'Sınav Adı',
                    hintText: 'Örn: Vize',
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    secilenTarih == null
                        ? 'Tarih Seç'
                        : tarihYaz(secilenTarih!),
                  ),
                  onPressed: () async {
                    final tarih = await showDatePicker(
                      context: dialogContext,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );

                    if (tarih != null) {
                      setDialogState(() {
                        secilenTarih = tarih;
                      });
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('İptal'),
              ),
              ElevatedButton(
                onPressed: () {
                  final ad = controller.text.trim();

                  if (ad.isEmpty || secilenTarih == null) {
                    return;
                  }

                  setState(() {
                    sinavlar.add(
                      Sinav(
                        ders: secilenDers,
                        ad: ad,
                        tarih: secilenTarih!,
                      ),
                    );

                    sinavlar.sort(
                      (a, b) => a.tarih.compareTo(b.tarih),
                    );
                  });
verileriKaydet();
                  Navigator.pop(dialogContext);
                },
                child: const Text('Kaydet'),
              ),
            ],
          );
        },
      ),
    );

    controller.dispose();
  }

  String tarihYaz(DateTime tarih) {
    return '${tarih.day}.${tarih.month}.${tarih.year}';
  }

  int kalanGun(DateTime tarih) {
    final bugun = DateUtils.dateOnly(DateTime.now());
    final sinavGunu = DateUtils.dateOnly(tarih);

    return sinavGunu.difference(bugun).inDays;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        bottomNavigationBar: BottomNavigationBar(
  currentIndex: seciliSayfa,
  onTap: (index) {
    setState(() {
      seciliSayfa = index;
    });
  },
  items: const [
    BottomNavigationBarItem(
      icon: Icon(Icons.home),
      label: 'Ana Sayfa',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.calendar_month),
      label: 'Sınavlar',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.menu_book),
      label: 'Çalışma Planı',
    ),
  ],
),
  appBar: AppBar(
    title: const Text('Sınav ve Ders Takip'),
    backgroundColor: Colors.deepPurple,
    foregroundColor: Colors.white,
  ),
  body: seciliSayfa == 0
      ? ListView(
    
    
      
        padding: const EdgeInsets.all(16),
        children: [
          Card(
  color: Colors.deepPurple.shade50,
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        Column(
          children: [
            const Icon(Icons.book, color: Colors.deepPurple),
            Text(
              '${dersler.length}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text('Ders'),
          ],
        ),
        Column(
          children: [
            const Icon(Icons.event, color: Colors.orange),
            Text(
              '${sinavlar.length}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text('Sınav'),
          ],
        ),
        Column(
          children: [
            const Icon(Icons.schedule, color: Colors.green),
            Text(
              '${sinavlar.where((s) => kalanGun(s.tarih) >= 0).length}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text('Yaklaşan'),
          ],
        ),
      ],
    ),
  ),
),
Row(
  children: [
    Expanded(
      child: Card(
        color: Colors.green.shade50,
        child: ListTile(
          leading: const Icon(
            Icons.check_circle,
            color: Colors.green,
          ),
          title: const Text('Geçilen'),
          subtitle: Text(
            '${dersler.where((ders) {
              final ort = ortalamaHesapla(ders);
              return ort != null && ort >= 50;
            }).length} ders',
          ),
        ),
      ),
    ),
    Expanded(
      child: Card(
        color: Colors.red.shade50,
        child: ListTile(
          leading: const Icon(
            Icons.cancel,
            color: Colors.red,
          ),
          title: const Text('Kalınan'),
          subtitle: Text(
            '${dersler.where((ders) {
              final ort = ortalamaHesapla(ders);
              return ort != null && ort < 50;
            }).length} ders',
          ),
        ),
      ),
    ),
  ],
),
const SizedBox(height: 20),
          const Text(
            'Derslerim',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          if (dersler.isEmpty)
            const Text('Henüz ders eklenmedi.'),

          ...dersler.map(
  (ders) => Card(
    child: ListTile(
      
      leading: const Icon(
        Icons.book,
        color: Colors.deepPurple,
      ),
      title: Text(ders),
      trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    IconButton(
      icon: const Icon(
        Icons.edit,
        color: Colors.blue,
      ),
      onPressed: () => dersDuzenle(ders),
    ),
    IconButton(
      icon: const Icon(
        Icons.delete_outline,
        color: Colors.red,
      ),
      onPressed: () async {
        setState(() {
          dersler.remove(ders);
        });
        await verileriKaydet();
      },
    ),
  ],
),
    ),
  ),
),

          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: dersEkle,
            icon: const Icon(Icons.add),
            label: const Text('Ders Ekle'),
          ),

          const SizedBox(height: 30),

          const Text(
            'Sınav Takvimi',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          if (sinavlar.isEmpty)
            const Text('Henüz sınav eklenmedi.'),
...dersler.map((ders) {
  final ortalama = ortalamaHesapla(ders);

  if (ortalama == null) {
    return const SizedBox.shrink();
  }

  return Card(
    color: Colors.deepPurple.shade50,
    child: ListTile(
      leading: const Icon(
        Icons.calculate,
        color: Colors.deepPurple,
      ),
      title: Text('$ders Ortalaması'),
      trailing: Text(
        ortalama.toStringAsFixed(2),
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}),
const SizedBox(height: 12),
          ...sinavlar.map((sinav) {
            final gun = kalanGun(sinav.tarih);

            String durum;

            if (gun < 0) {
  durum = 'Sınav geçti';
} else if (gun == 0) {
  durum = '🔴 Bugün sınavın var!';
} else if (gun == 1) {
  durum = '🟠 Yarın sınavın var!';
} else if (gun <= 3) {
  durum = '⚠️ $gun gün kaldı!';
} else {
  durum = '$gun gün kaldı';
}

            return Card(
              child: ListTile(
                leading: const Icon(
                  Icons.event,
                  color: Colors.deepPurple,
                ),
                title: Text('${sinav.ders} - ${sinav.ad}'),
   trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    IconButton(
      icon: const Icon(Icons.edit, color: Colors.blue),
      onPressed: () => sinavDuzenle(sinav),
    ),
    IconButton(
      icon: const Icon(
        Icons.delete_outline,
        color: Colors.red,
      ),
      onPressed: () async {
        setState(() {
          sinavlar.remove(sinav);
        });
        await verileriKaydet();
      },
    ),
  ],
),
                
                subtitle: Text(
  durum,
  style: TextStyle(
    fontWeight: FontWeight.bold,
    color: gun <= 3
        ? Colors.red
        : gun <= 7
            ? Colors.orange
            : Colors.green,
  ),
),
              ),
            );
          }),

          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: sinavEkle,
            icon: const Icon(Icons.calendar_month),
            label: const Text('Sınav Ekle'),
          ),
        ],
      )
      : seciliSayfa == 1
          ? ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Sınav Notlarım',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 16),

      if (sinavlar.isEmpty)
        const Center(
          child: Text('Henüz sınav eklenmedi.'),
        ),
...dersler.map((ders) {
  final ortalama = ortalamaHesapla(ders);

  if (ortalama == null) {
    return const SizedBox.shrink();
  }

  return Card(
    color: Colors.deepPurple.shade50,
    child: ListTile(
      leading: const Icon(
        Icons.calculate,
        color: Colors.deepPurple,
      ),
      title: Text('$ders Ortalaması'),
      trailing: Text(
        ortalama.toStringAsFixed(2),
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}),
      ...sinavlar.map((sinav) {
        return Card(
          child: ListTile(
            onTap: () => sinavNotuGir(sinav),
            leading: const Icon(
              Icons.assignment,
              color: Colors.deepPurple,
            ),
            title: Text(sinav.ders),
            subtitle: Text(sinav.ad),
            trailing: Column(
  mainAxisAlignment: MainAxisAlignment.center,
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.end,
  children: [
    Text(
      sinav.not == null
          ? 'Not girilmedi'
          : '${sinav.not}',
    ),
    if (sinav.not != null)
      Text(
        sinav.not! >= 50 ? 'BAŞARILI' : 'BAŞARISIZ',
        style: TextStyle(
          color: sinav.not! >= 50
              ? Colors.green
              : Colors.red,
          fontWeight: FontWeight.bold,
        ),
      ),
  ],
),
          ),
        );
      }),
    ],
  )
          : ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Çalışma Planım',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Günlük ders çalışma programını buradan yönetebilirsin.',
      ),
      const SizedBox(height: 20),
      Builder(
  builder: (context) {
    final toplam = calismaPlanlari.length;

    final tamamlanan = calismaPlanlari
        .where((plan) => plan['tamamlandi'] == true)
        .length;

    final ilerleme = toplam == 0
        ? 0.0
        : tamamlanan / toplam;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Çalışma İlerlemesi: %${(ilerleme * 100).toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: ilerleme,
              minHeight: 10,
              color: Colors.green,
              backgroundColor: Colors.grey.shade300,
            ),
            const SizedBox(height: 8),
            Text(
              '$tamamlanan / $toplam çalışma tamamlandı',
            ),
          ],
        ),
      ),
    );
  },
),
      if (calismaPlanlari.isEmpty)
  const Card(
    child: ListTile(
      leading: Icon(
        Icons.menu_book,
        color: Colors.deepPurple,
      ),
      title: Text('Henüz çalışma planı eklenmedi'),
      subtitle: Text(
        'İlk çalışma programını oluşturarak başla.',
      ),
    ),
  ),

...calismaPlanlari.map((plan) {
  final tamamlandi = plan['tamamlandi'] == true;

  return Card(
    child: CheckboxListTile(
   secondary: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    IconButton(
      icon: const Icon(
        Icons.edit,
        color: Colors.blue,
      ),
      onPressed: () => calismaDuzenle(plan),
    ),
    IconButton(
      icon: const Icon(
        Icons.delete,
        color: Colors.red,
      ),
      onPressed: () async {
        setState(() {
          calismaPlanlari.remove(plan);
        });
        await verileriKaydet();
      },
    ),
  ],
),
      title: Text(plan['ders'].toString()),
      subtitle: Text('${plan['sure']} dakika çalışma'),
      value: tamamlandi,
      onChanged: (deger) async {
        setState(() {
          plan['tamamlandi'] = deger ?? false;
        });
        await verileriKaydet();
      },
    ),
  );
}),
      const SizedBox(height: 16),

ElevatedButton.icon(
  onPressed: calismaEkle,
  icon: const Icon(Icons.add),
  label: const Text('Çalışma Ekle'),
),
    ],
  ),
    );
  }
}