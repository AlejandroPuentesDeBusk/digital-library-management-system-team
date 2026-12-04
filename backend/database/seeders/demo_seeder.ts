import { BaseSeeder } from '@adonisjs/lucid/seeders'
import User from '#models/user'
import Book from '#models/book'

/**
 * Local demo data. These accounts exist only on a developer machine;
 * the seeder refuses to run in production.
 */
export default class DemoSeeder extends BaseSeeder {
  static environment = ['development', 'test']

  async run() {
    await User.updateOrCreate(
      { email: 'admin@library.test' },
      { fullName: 'Demo Admin', password: 'DemoAdmin123!', role: 'admin' }
    )
    await User.updateOrCreate(
      { email: 'student@library.test' },
      { fullName: 'Demo Student', password: 'DemoStudent123!', role: 'student' }
    )

    const books = [
      {
        title: 'The Hobbit',
        author: 'J.R.R. Tolkien',
        key: 'OL27482W',
        cover: 14627509,
        copies: 3,
      },
      {
        title: 'Clean Code',
        author: 'Robert C. Martin',
        key: 'OL17618370W',
        cover: 8065615,
        copies: 2,
      },
      {
        title: 'The Pragmatic Programmer',
        author: 'Andrew Hunt, Dave Thomas',
        key: 'OL5748544W',
        cover: 10143650,
        copies: 1,
      },
      {
        title: 'Cien años de soledad',
        author: 'Gabriel García Márquez',
        key: 'OL274505W',
        cover: 12627383,
        copies: 2,
      },
      {
        title: 'Don Quijote de la Mancha',
        author: 'Miguel de Cervantes Saavedra',
        key: 'OL503666W',
        cover: 14428305,
        copies: 1,
      },
      { title: '1984', author: 'George Orwell', key: 'OL1168083W', cover: 9267242, copies: 2 },
    ]

    for (const book of books) {
      await Book.updateOrCreate(
        { externalKey: `/works/${book.key}` },
        {
          title: book.title,
          author: book.author,
          coverUrl: `https://covers.openlibrary.org/b/id/${book.cover}-M.jpg`,
          copies: book.copies,
        }
      )
    }
  }
}
