import 'package:flutter/material.dart';

/// Each road covers this many levels, then the list repeats.
const perRoad = 10;

enum Plants { none, cacti, pines }

class Road {
  const Road({
    required this.name,
    required this.sky,
    required this.sky2,
    required this.sun,
    required this.far,
    required this.mid,
    required this.near,
    required this.road,
    required this.line,
    required this.plant,
    required this.sign,
    required this.ink,
    required this.bad,
    required this.hud,
    this.plants = Plants.none,
    this.night = false,
  });

  final String name;
  final int sky, sky2, sun, far, mid, near, road, line, plant;
  final Color sign, ink, bad, hud;
  final Plants plants;
  final bool night;

  static Road of(int level) =>
      roads[((level - 1) ~/ perRoad) % roads.length];

  /// The painted landscape behind the sign.
  String get scenery {
    String c(int v) => '#${v.toRadixString(16).padLeft(6, '0')}';
    final extra = switch (plants) {
      Plants.none => '',
      Plants.cacti => '<g fill="${c(plant)}">$_cacti</g>',
      Plants.pines => '<g fill="${c(plant)}">$_pines</g>',
    };
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 900">'
        '<defs><linearGradient id="s" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="${c(sky)}"/>'
        '<stop offset="1" stop-color="${c(sky2)}"/></linearGradient></defs>'
        '<rect width="1200" height="900" fill="url(#s)"/>'
        '<circle cx="780" cy="190" r="74" fill="${c(sun)}"/>'
        '${night ? _stars : ''}'
        '<path fill="${c(far)}" d="M0 560Q110 420 230 470T430 440Q520 340 620 430T830 420Q960 330 1060 440T1200 430V900H0Z"/>'
        '<path fill="${c(mid)}" d="M0 640Q180 540 380 600T760 580Q980 520 1200 610V900H0Z"/>'
        '<path fill="${c(near)}" d="M0 720Q300 640 600 690T1200 680V900H0Z"/>'
        '<path fill="${c(road)}" d="M585 686H621L900 900H330Z"/>'
        '<path fill="${c(line)}" d="M600 700H606L609 726H598ZM597 744H610L615 784H593ZM591 806H617L625 900H583Z"/>'
        '$extra</svg>';
  }
}

const _stars = '<g fill="#ffffff"><circle cx="420" cy="90" r="3"/>'
    '<circle cx="520" cy="210" r="2"/><circle cx="640" cy="70" r="2.5"/>'
    '<circle cx="300" cy="180" r="2.5"/><circle cx="900" cy="80" r="3"/>'
    '<circle cx="1010" cy="240" r="2"/><circle cx="160" cy="70" r="2"/>'
    '<circle cx="450" cy="320" r="2"/><circle cx="700" cy="330" r="2.5"/></g>';
const _cacti = '<path d="M196 760V590a20 20 0 0 1 40 0v60h16v-34a13 13 0 0 1 26 0v44q0 18-18 18h-24v82zM196 712h-24q-18 0-18-18v-40a12 12 0 0 1 24 0v30h18z"/>'
    '<path d="M972 740V600a17 17 0 0 1 34 0v140zM1006 690h18q16 0 16-16v-38a11 11 0 0 0-22 0v28h-12zM972 670h-14q-14 0-14-14v-28a10 10 0 0 1 20 0v20h8z"/>';
const _pines = '<path d="M150 770l70-190 70 190zM170 690l50-150 50 150zM300 760l46-130 46 130zM40 780l60-170 60 170zM880 750l56-160 56 160zM980 770l74-210 74 210zM1000 680l54-160 54 160zM820 740l34-100 34 100z"/>';

const birdSvg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 56">'
    '<path d="M27 44v10M36 44v10" fill="none" stroke="#2a2430" stroke-width="3" stroke-linecap="round"/>'
    '<path d="M4 22l16 6-4 10z" fill="#b92f22"/>'
    '<path d="M14 30C14 14 26 6 38 6c10 0 17 7 17 17 0 14-9 23-22 23-11 0-19-6-19-16z" fill="#e5432f"/>'
    '<path d="M26 45c12 3 26-4 28-18-6 4-18 5-28 18z" fill="#ffe2c4"/>'
    '<path d="M18 27c10-4 20 0 20 9-8 5-18 3-20-9z" fill="#b92f22"/>'
    '<path d="M53 16l10 5-10 5z" fill="#ffb01f"/>'
    '<circle cx="44" cy="17" r="4.6" fill="#ffffff"/>'
    '<circle cx="45.4" cy="17" r="2.4" fill="#1d1a22"/></svg>';

const dark = Color(0xff1d1a22);

const roads = [
  Road(
    name: 'Desert road', plants: Plants.cacti,
    sky: 0x8fd3e8, sky2: 0xfbe7b8, sun: 0xfff3c9, far: 0xe9a56b, mid: 0xdd8449,
    near: 0xc96a35, road: 0x54474f, line: 0xffe08a, plant: 0x3f7d4f,
    sign: Color(0xffffc91f), ink: dark, bad: Color(0xffd3122a), hud: dark,
  ),
  Road(
    name: 'Coast road',
    sky: 0xffd9c2, sky2: 0xfff2dc, sun: 0xff8f6b, far: 0x7cc4d4, mid: 0x3f9fbb,
    near: 0xf0d59a, road: 0x6a6670, line: 0xffffff, plant: 0x3f7d4f,
    sign: Color(0xff1556b5), ink: Color(0xffffffff), bad: Color(0xffff9a5c), hud: dark,
  ),
  Road(
    name: 'Forest road', plants: Plants.pines,
    sky: 0xbfe6d2, sky2: 0xf1f7d9, sun: 0xffffff, far: 0x86bd97, mid: 0x4f9468,
    near: 0x2f6f4c, road: 0x4b4a50, line: 0xffffff, plant: 0x1f5439,
    sign: Color(0xff8a4b22), ink: Color(0xfffff6e3), bad: Color(0xffffb13d), hud: Color(0xff17331f),
  ),
  Road(
    name: 'Roadworks', plants: Plants.cacti,
    sky: 0xf7c9d0, sky2: 0xffeacb, sun: 0xfff6d6, far: 0xc793a8, mid: 0x9d6b86,
    near: 0x74506b, road: 0x3f3843, line: 0xffc91f, plant: 0x4c3a52,
    sign: Color(0xffff8a1f), ink: dark, bad: Color(0xffa30022), hud: dark,
  ),
  Road(
    name: 'Night highway', plants: Plants.pines, night: true,
    sky: 0x16204d, sky2: 0x4a4b8c, sun: 0xf5f0d8, far: 0x33377a, mid: 0x252a62,
    near: 0x1a1d49, road: 0x0f1130, line: 0xffc91f, plant: 0x12153a,
    sign: Color(0xff0f7a4f), ink: Color(0xffffffff), bad: Color(0xffffc145), hud: Color(0xffffffff),
  ),
];
