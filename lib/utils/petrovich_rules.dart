// Сгенерировано из petrovich-rules (rules.json), только родительный и
// дательный падежи. https://github.com/petrovich/petrovich-rules
//
// The MIT License (MIT). Copyright (c) 2013 Petrovich Developers.
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files, to deal in the Software
// without restriction, subject to including this notice in all copies.
// ignore_for_file: lines_longer_than_80_chars

/// Правило: пол ('male' | 'female' | 'androgynous'), окончания (или целые
/// слова для исключений), модификаторы [родительный, дательный], теги.
typedef PetrovichRule = ({
  String gender,
  List<String> test,
  List<String> mods,
  List<String> tags
});

typedef PetrovichSet = ({
  List<PetrovichRule> exceptions,
  List<PetrovichRule> suffixes
});

const PetrovichSet petrovichLastname = (
  exceptions: [
    (
      gender: 'androgynous',
      test: [
        'бонч',
        'абдул',
        'белиц',
        'гасан',
        'дюссар',
        'дюмон',
        'книппер',
        'корвин',
        'ван',
        'шолом',
        'тер',
        'призван',
        'мелик',
        'вар',
        'фон'
      ],
      mods: ['.', '.'],
      tags: ['first_word']
    ),
    (
      gender: 'androgynous',
      test: [
        'дюма',
        'тома',
        'дега',
        'люка',
        'ферма',
        'гамарра',
        'петипа',
        'шандра',
        'скаля',
        'каруана'
      ],
      mods: ['.', '.'],
      tags: []
    ),
    (
      gender: 'androgynous',
      test: [
        'гусь',
        'ремень',
        'камень',
        'онук',
        'богода',
        'нечипас',
        'долгопалец',
        'маненок',
        'рева',
        'кива',
        'щёлок'
      ],
      mods: ['.', '.'],
      tags: []
    ),
    (
      gender: 'male',
      test: ['вий', 'сой', 'цой', 'хой'],
      mods: ['-я', '-ю'],
      tags: []
    ),
    (
      gender: 'male',
      test: ['грин', 'дарвин', 'регин', 'цин'],
      mods: ['а', 'у'],
      tags: []
    ),
  ],
  suffixes: [
    (
      gender: 'female',
      test: [
        'б',
        'в',
        'г',
        'д',
        'ж',
        'з',
        'й',
        'к',
        'л',
        'м',
        'н',
        'п',
        'р',
        'с',
        'т',
        'ф',
        'х',
        'ц',
        'ч',
        'ш',
        'щ',
        'ъ',
        'ь'
      ],
      mods: ['.', '.'],
      tags: []
    ),
    (gender: 'androgynous', test: ['орота'], mods: ['.', '.'], tags: []),
    (gender: 'female', test: ['ска', 'цка'], mods: ['-ой', '-ой'], tags: []),
    (gender: 'female', test: ['чая'], mods: ['--ей', '--ей'], tags: []),
    (gender: 'male', test: ['чий'], mods: ['--его', '--ему'], tags: []),
    (gender: 'female', test: ['жая'], mods: ['--ей', '--ей'], tags: []),
    (
      gender: 'female',
      test: ['цкая', 'ская', 'ная', 'ая'],
      mods: ['--ой', '--ой'],
      tags: []
    ),
    (gender: 'female', test: ['яя'], mods: ['--ей', '--ей'], tags: []),
    (gender: 'male', test: ['иной', 'уй'], mods: ['-я', '-ю'], tags: []),
    (gender: 'androgynous', test: ['ца'], mods: ['-ы', '-е'], tags: []),
    (gender: 'male', test: ['рих'], mods: ['а', 'у'], tags: []),
    (gender: 'androgynous', test: ['ия'], mods: ['-и', '-и'], tags: []),
    (
      gender: 'androgynous',
      test: ['иа', 'аа', 'оа', 'уа', 'ыа', 'еа', 'юа', 'эа'],
      mods: ['.', '.'],
      tags: []
    ),
    (
      gender: 'androgynous',
      test: ['о', 'е', 'э', 'и', 'ы', 'у', 'ю'],
      mods: ['.', '.'],
      tags: []
    ),
    (gender: 'male', test: ['их', 'ых'], mods: ['.', '.'], tags: []),
    (
      gender: 'female',
      test: ['ова', 'ева', 'на', 'ёва'],
      mods: ['-ой', '-ой'],
      tags: []
    ),
    (
      gender: 'androgynous',
      test: ['га', 'ка', 'ха', 'ча', 'ща', 'жа', 'ша'],
      mods: ['-и', '-е'],
      tags: []
    ),
    (gender: 'androgynous', test: ['а'], mods: ['-ы', '-е'], tags: []),
    (gender: 'male', test: ['ь'], mods: ['-я', '-ю'], tags: []),
    (gender: 'androgynous', test: ['я'], mods: ['-и', '-е'], tags: []),
    (gender: 'male', test: ['обей'], mods: ['--ья', '--ью'], tags: []),
    (gender: 'male', test: ['ей'], mods: ['-я', '-ю'], tags: []),
    (
      gender: 'male',
      test: ['рн', 'ян', 'ан', 'йн'],
      mods: ['а', 'у'],
      tags: []
    ),
    (gender: 'male', test: ['ынец'], mods: ['--ца', '--цу'], tags: []),
    (
      gender: 'male',
      test: ['нец', 'мец', 'робец'],
      mods: ['--ца', '--цу'],
      tags: []
    ),
    (gender: 'male', test: ['ай'], mods: ['-я', '-ю'], tags: []),
    (gender: 'male', test: ['гой', 'кой'], mods: ['-го', '-му'], tags: []),
    (gender: 'male', test: ['ой'], mods: ['-го', '-му'], tags: []),
    (
      gender: 'male',
      test: ['ах', 'ав', 'ив', 'шток'],
      mods: ['а', 'у'],
      tags: []
    ),
    (
      gender: 'male',
      test: ['ший', 'щий', 'жий', 'ний'],
      mods: ['--его', '--ему'],
      tags: []
    ),
    (
      gender: 'male',
      test: ['ый', 'кий', 'хий'],
      mods: ['--ого', '--ому'],
      tags: []
    ),
    (gender: 'male', test: ['ий'], mods: ['-я', '-ю'], tags: []),
    (gender: 'male', test: ['ок', 'ек'], mods: ['а', 'у'], tags: []),
    (
      gender: 'male',
      test: ['обец', 'швец', 'ьвец'],
      mods: ['а', 'у'],
      tags: []
    ),
    (
      gender: 'male',
      test: ['аец', 'иец', 'еец'],
      mods: ['--йца', '--йцу'],
      tags: []
    ),
    (gender: 'male', test: ['опец'], mods: ['--ца', '--цу'], tags: []),
    (
      gender: 'male',
      test: ['вец', 'сец', 'убец', 'ырец'],
      mods: ['--ца', '--цу'],
      tags: []
    ),
    (gender: 'male', test: ['ц', 'ч', 'ш', 'щ'], mods: ['а', 'у'], tags: []),
    (
      gender: 'male',
      test: [
        'ен',
        'нн',
        'он',
        'ун',
        'б',
        'г',
        'д',
        'ж',
        'з',
        'к',
        'л',
        'м',
        'п',
        'р',
        'с',
        'т',
        'ф',
        'х'
      ],
      mods: ['а', 'у'],
      tags: []
    ),
    (gender: 'male', test: ['в', 'н'], mods: ['а', 'у'], tags: []),
  ],
);

const PetrovichSet petrovichFirstname = (
  exceptions: [
    (gender: 'male', test: ['лев'], mods: ['--ьва', '--ьву'], tags: []),
    (gender: 'male', test: ['пётр'], mods: ['---етра', '---етру'], tags: []),
    (gender: 'male', test: ['павел'], mods: ['--ла', '--лу'], tags: []),
    (gender: 'male', test: ['яша'], mods: ['-и', '-е'], tags: []),
    (gender: 'male', test: ['илья'], mods: ['-и', '-е'], tags: []),
    (gender: 'male', test: ['шота'], mods: ['.', '.'], tags: []),
    (
      gender: 'female',
      test: ['агидель', 'жизель', 'нинель', 'рашель', 'рахиль'],
      mods: ['-и', '-и'],
      tags: []
    ),
    (
      gender: 'female',
      test: ['алия', 'альфия', 'асия', 'галия', 'гульфия', 'зульфия'],
      mods: ['-и', '-е'],
      tags: []
    ),
  ],
  suffixes: [
    (
      gender: 'androgynous',
      test: ['е', 'ё', 'и', 'о', 'у', 'ы', 'э', 'ю'],
      mods: ['.', '.'],
      tags: []
    ),
    (gender: 'male', test: ['уа', 'иа'], mods: ['.', '.'], tags: []),
    (
      gender: 'female',
      test: [
        'б',
        'в',
        'г',
        'д',
        'ж',
        'з',
        'й',
        'к',
        'л',
        'м',
        'н',
        'п',
        'р',
        'с',
        'т',
        'ф',
        'х',
        'ц',
        'ч',
        'ш',
        'щ',
        'ъ',
        'иа',
        'ль'
      ],
      mods: ['.', '.'],
      tags: []
    ),
    (gender: 'female', test: ['ь'], mods: ['-и', '-и'], tags: []),
    (gender: 'male', test: ['ь'], mods: ['-я', '-ю'], tags: []),
    (
      gender: 'androgynous',
      test: ['га', 'ка', 'ха', 'ча', 'ща', 'жа'],
      mods: ['-и', '-е'],
      tags: []
    ),
    (gender: 'female', test: ['ша'], mods: ['-и', '-е'], tags: []),
    (gender: 'male', test: ['ша', 'ча', 'жа'], mods: ['-и', '-е'], tags: []),
    (gender: 'androgynous', test: ['а'], mods: ['-ы', '-е'], tags: []),
    (gender: 'female', test: ['ка', 'га', 'ха'], mods: ['-и', '-е'], tags: []),
    (gender: 'female', test: ['ца'], mods: ['-ы', '-е'], tags: []),
    (gender: 'female', test: ['а'], mods: ['-ы', '-е'], tags: []),
    (gender: 'female', test: ['ия'], mods: ['-и', '-и'], tags: []),
    (gender: 'androgynous', test: ['я'], mods: ['-и', '-е'], tags: []),
    (gender: 'male', test: ['ий'], mods: ['-я', '-ю'], tags: []),
    (gender: 'male', test: ['ей', 'й'], mods: ['-я', '-ю'], tags: []),
    (gender: 'male', test: ['бек'], mods: ['-ка', '-ку'], tags: []),
    (gender: 'male', test: ['ек', 'ёк'], mods: ['--ька', '--ьку'], tags: []),
    (gender: 'male', test: ['ш', 'ж'], mods: ['а', 'у'], tags: []),
    (
      gender: 'male',
      test: [
        'б',
        'в',
        'г',
        'д',
        'ж',
        'з',
        'к',
        'л',
        'м',
        'н',
        'п',
        'р',
        'с',
        'т',
        'ф',
        'х',
        'ц',
        'ч'
      ],
      mods: ['а', 'у'],
      tags: []
    ),
    (
      gender: 'androgynous',
      test: ['ния', 'рия', 'вия'],
      mods: ['-и', '-и'],
      tags: []
    ),
  ],
);

const PetrovichSet petrovichMiddlename = (
  exceptions: [
    (
      gender: 'androgynous',
      test: ['борух'],
      mods: ['.', '.'],
      tags: ['first_word']
    ),
  ],
  suffixes: [
    (gender: 'male', test: ['мич', 'ьич', 'кич'], mods: ['а', 'у'], tags: []),
    (gender: 'male', test: ['ич'], mods: ['а', 'у'], tags: []),
    (gender: 'female', test: ['на'], mods: ['-ы', '-е'], tags: []),
  ],
);

/// Полный текст лицензии petrovich-rules — для страницы «Лицензии».
const petrovichLicense = '''
The MIT License (MIT)

Copyright (c) 2013 Petrovich Developers

Permission is hereby granted, free of charge, to any person obtaining a copy of
this software and associated documentation files (the "Software"), to deal in
the Software without restriction, including without limitation the rights to
use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of
the Software, and to permit persons to whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS
FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER
IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN
CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.''';
