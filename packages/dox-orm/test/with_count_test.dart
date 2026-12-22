import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';
import 'models/artist/artist.model.dart';
import 'models/artist_song/artist_song.model.dart';
import 'models/blog/blog.model.dart';
import 'models/blog_info/blog_info.model.dart';
import 'models/song/song.model.dart';

void main() async {
  await initQueryBuilder();

  group('withCount |', () {
    setUp(() async {
      for (String t in <String>[
        'blog',
        'blog_info',
        'artist',
        'song',
        'artist_song',
      ]) {
        await Schema().dropIfExists(t);
      }
      await Schema().create('blog', (Table table) {
        table.id('uid');
        table.string('title');
        table.string('status').withDefault('active');
        table.text('body');
        table.string('slug').nullable();
        table.softDeletes();
        table.timestamps();
      });
      await Schema().create('blog_info', (Table table) {
        table.id();
        table.json('info');
        table.integer('blog_id');
        table.timestamps();
      });
      await Schema().create('artist', (Table table) {
        table.id();
        table.string('name');
        table.timestamps();
      });
      await Schema().create('song', (Table table) {
        table.id();
        table.string('title');
        table.timestamps();
      });
      await Schema().create('artist_song', (Table table) {
        table.id();
        table.integer('song_id');
        table.integer('artist_id');
        table.timestamps();
      });

      await Blog().insertMultiple(<Map<String, dynamic>>[
        <String, dynamic>{'title': 'one', 'body': 'x'},
        <String, dynamic>{'title': 'two', 'body': 'x'},
      ]);
      await BlogInfo().insertMultiple(<Map<String, dynamic>>[
        <String, dynamic>{
          'blog_id': 1,
          'info': <String, dynamic>{'n': 'a'},
        },
        <String, dynamic>{
          'blog_id': 1,
          'info': <String, dynamic>{'n': 'b'},
        },
        <String, dynamic>{
          'blog_id': 1,
          'info': <String, dynamic>{'n': 'c'},
        },
      ]);

      await Artist().insertMultiple(<Map<String, String>>[
        <String, String>{'name': 'x'},
        <String, String>{'name': 'y'},
      ]);
      await Song().insertMultiple(<Map<String, String>>[
        <String, String>{'title': 's1'},
        <String, String>{'title': 's2'},
        <String, String>{'title': 's3'},
      ]);
      await ArtistSong().insertMultiple(<Map<String, int>>[
        <String, int>{'song_id': 1, 'artist_id': 1},
        <String, int>{'song_id': 2, 'artist_id': 1},
        <String, int>{'song_id': 3, 'artist_id': 2},
      ]);
    });

    tearDown(() async {
      for (String t in <String>[
        'blog',
        'blog_info',
        'artist',
        'song',
        'artist_song',
      ]) {
        await Schema().dropIfExists(t);
      }
    });

    test('hasMany count with eager loading', () async {
      List<Blog> blogs = await Blog()
          .withCount('blogInfos')
          .orderBy('uid')
          .get();
      expect(blogs.first.countOf('blogInfos'), 3);
      expect(blogs.first.blogInfos.length, 3);
      expect(blogs.last.countOf('blogInfos'), 0);
      expect(blogs.first.toJson()['blog_infos_count'], 3);
    });

    test('count with a where and an alias', () async {
      Blog? blog = await Blog()
          .withCount('blogInfos')
          .withCount('blogInfos as small_count', (QueryBuilder<dynamic> q) {
            q.where('id', '<', 3);
          })
          .where('title', 'one')
          .getFirst();
      expect(blog?.countOf('blogInfos'), 3);
      expect(blog?.aggregate('small_count'), 2);
    });

    /// the where and the withCount() use one raw value name. A write that
    /// lost the value would change the wrong rows (all of them on MySQL).
    test('one value name in the where and in withCount()', () async {
      Blog shared() {
        Blog blog = Blog();
        blog
            .whereRaw(
              'NOT EXISTS (SELECT 1 FROM blog_info i '
              'WHERE i.blog_id = blog.uid AND i.id >= @min)',
              <String, dynamic>{'min': 1},
            )
            .withCount('blogInfos', (QueryBuilder<dynamic> q) {
              q.whereRaw('blog_info.id >= @min', <String, dynamic>{'min': 1});
            });
        return blog;
      }

      QueryBuilder<Blog> query = shared();
      expect((await query.get()).single.title, 'two');
      expect(await query.count(), 1);
      expect(await query.pluck('title'), <String>['two']);
      expect((await query.paginate(currentPage: 1, perPage: 5)).total, 1);
      expect((await query.paginate(currentPage: 1, perPage: 5)).total, 1);
      await query.update(<String, dynamic>{'slug': 'x'});
      expect(await Blog().where('slug', 'x').count(), 1);
      expect(await query.forceDelete(), 1);
      expect(await Blog().pluck('title'), <String>['one']);
    });

    /// each aggregate has its own names, so one name can have a value in
    /// the where and another one in each aggregate
    test('one value name with a value in each part', () async {
      void Function(QueryBuilder<dynamic>) below(int max) =>
          (QueryBuilder<dynamic> q) {
            q.whereRaw('blog_info.id <= @max', <String, dynamic>{'max': max});
          };
      QueryBuilder<Blog> query = Blog()
          .whereRaw('uid <= @max', <String, dynamic>{'max': 1})
          .withCount('blogInfos as a', below(2))
          .withCount('blogInfos as b', below(3));
      for (int run = 0; run < 2; run++) {
        Blog blog = (await query.get()).single;
        expect(blog.aggregate('a'), 2);
        expect(blog.aggregate('b'), 3);
        expect(await query.count(), 1);
      }
      expect((await query.cursor().toList()).single.aggregate('a'), 2);
      expect(await query.forceDelete(), 1);
      expect(await Blog().pluck('title'), <String>['two']);
    });

    /// a part with no value of its own uses the value of a callback
    test('a value of one callback that other parts use', () async {
      Blog counted() {
        Blog blog = Blog();
        blog.withCount('blogInfos as a', (QueryBuilder<dynamic> q) {
          q.whereRaw('blog_info.id <= @max', <String, dynamic>{'max': 2});
        });
        return blog;
      }

      Blog? blog = await counted()
          .withSum('blogInfos as s', 'id', (QueryBuilder<dynamic> q) {
            q.whereRaw('blog_info.id <= @max');
          })
          .orderBy('uid')
          .getFirst();
      expect(blog?.aggregate('a'), 2);
      expect(blog?.aggregate('s'), 3);

      QueryBuilder<Blog> query = counted().whereRaw('uid < @max');
      expect((await query.get()).single.title, 'one');
      expect(await query.count(), 1);

      /// the query gets its own value, the callback keeps its value
      query.whereRaw('uid <= @max', <String, dynamic>{'max': 1});
      expect(await query.get(), isEmpty);
      query = counted();
      await query.get();
      query.selectRaw('uid, uid + @max as n', <String, dynamic>{'max': 5});
      blog = (await query.orderBy('uid').get()).first;
      expect(blog.originalMap['n'], 6);
      expect(blog.aggregate('a'), 2);
    });

    test('a raw name that looks like a name of the ORM', () async {
      Blog? blog = await Blog()
          .withCount('blogInfos as a', (QueryBuilder<dynamic> q) {
            q.where('id', '>', 0).whereRaw(
              'blog_info.id <= @id_p0',
              <String, dynamic>{'id_p0': 2},
            );
          })
          .find(1);
      expect(blog?.aggregate('a'), 2);
    });

    test('a callback that gives a new value in each run', () async {
      int max = 0;
      void next(QueryBuilder<dynamic> q) =>
          q.whereRaw('blog_info.id <= @max', <String, dynamic>{'max': ++max});
      QueryBuilder<Blog> query = Blog()
          .withCount('blogInfos as a', next)
          .withCount('blogInfos as b', next)
          .orderBy('uid');
      Blog blog = (await query.get()).first;
      expect(<dynamic>[blog.aggregate('a'), blog.aggregate('b')], <int>[1, 2]);
      expect((await query.get()).first.aggregate('a'), 3);
    });

    test('one query object, used again', () async {
      QueryBuilder<Blog> query = Blog()
          .withCount('blogInfos as small', (QueryBuilder<dynamic> q) {
            q.where('id', '<', 3);
          })
          .orderBy('uid');
      expect((await query.get()).first.aggregate('small'), 2);
      expect(await query.count(), 2);
      expect(await query.pluck('title'), <String>['one', 'two']);
      expect((await query.paginate(currentPage: 1, perPage: 1)).total, 2);
      expect((await query.paginate(currentPage: 2, perPage: 1)).total, 2);
      expect((await query.all()).length, 2);
    });

    test('find, paginate and count work with withCount', () async {
      Blog? blog = await Blog().withCount('blogInfos').find(1);
      expect(blog?.countOf('blogInfos'), 3);

      Pagination<Blog> page = await Blog()
          .withCount('blogInfos')
          .paginate(currentPage: 1, perPage: 1);
      expect(page.total, 2);
      expect(page.data.first.countOf('blogInfos'), 3);
    });

    test('manyToMany count, sum and max', () async {
      List<Artist> artists = await Artist()
          .withCount('songs')
          .withSum('songs', 'id')
          .withMax('songs', 'id')
          .orderBy('id')
          .get();
      expect(artists.first.countOf('songs'), 2);
      expect(artists.last.countOf('songs'), 1);
      expect(artists.first.aggregate('songs_sum_id'), 3);
      expect(artists.first.aggregate('songs_max_id'), 2);
      expect(artists.last.aggregate('songs_max_id'), 3);
    });

    test('belongsTo is not supported', () async {
      expect(
        () => BlogInfo().withCount('blog').get(),
        throwsA(isA<UnsupportedError>()),
      );
    });
  });
}
