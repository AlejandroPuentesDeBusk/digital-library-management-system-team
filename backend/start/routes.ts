/*
|--------------------------------------------------------------------------
| Routes file
|--------------------------------------------------------------------------
|
| Every endpoint lives under /api. Public: register and login.
| Everything else needs a Bearer token; some routes also need a role.
|
*/

import router from '@adonisjs/core/services/router'
import { middleware } from '#start/kernel'

const AuthController = () => import('#controllers/auth_controller')
const UsersController = () => import('#controllers/users_controller')
const BooksController = () => import('#controllers/books_controller')
const ExternalBooksController = () => import('#controllers/external_books_controller')
const LoansController = () => import('#controllers/loans_controller')
const DashboardController = () => import('#controllers/dashboard_controller')
const BookSuggestionsController = () => import('#controllers/book_suggestions_controller')

/** Open Library work id inside a URL, for example "OL27482W". */
const WORK_ID = /^OL\d+W$/

router.get('/', async () => ({ name: 'Digital Library API', status: 'ok' }))

router
  .group(() => {
    // Public
    router.post('/auth/register', [AuthController, 'register'])
    router.post('/auth/login', [AuthController, 'login'])

    // Any signed-in user
    router
      .group(() => {
        router.post('/auth/logout', [AuthController, 'logout'])
        router.get('/users/me', [UsersController, 'me'])
        router.get('/books', [BooksController, 'index'])
        router.get('/books/:id', [BooksController, 'show']).where('id', router.matchers.number())
        router.get('/external-books/search', [ExternalBooksController, 'search'])
        router.get('/loans/me', [LoansController, 'myLoans'])

        // Students only
        router
          .group(() => {
            router.post('/loans', [LoansController, 'store'])
            router.post('/book-suggestions', [BookSuggestionsController, 'store'])
          })
          .use(middleware.role({ roles: ['student'] }))

        // Administrators only
        router
          .group(() => {
            router.get('/users', [UsersController, 'index'])
            router.post('/books', [BooksController, 'store'])
            router.post('/books/import', [BooksController, 'import'])
            router
              .patch('/books/:id', [BooksController, 'update'])
              .where('id', router.matchers.number())
            router
              .delete('/books/:id', [BooksController, 'destroy'])
              .where('id', router.matchers.number())
            router.get('/loans', [LoansController, 'index'])
            router
              .patch('/loans/:id/approve', [LoansController, 'approve'])
              .where('id', router.matchers.number())
            router
              .patch('/loans/:id/reject', [LoansController, 'reject'])
              .where('id', router.matchers.number())
            router
              .post('/loans/:id/return', [LoansController, 'markReturned'])
              .where('id', router.matchers.number())
            router.get('/book-suggestions', [BookSuggestionsController, 'index'])
            router
              .patch('/book-suggestions/:workId/dismiss', [BookSuggestionsController, 'dismiss'])
              .where('workId', WORK_ID)
            router.get('/dashboard', [DashboardController, 'show'])
          })
          .use(middleware.role({ roles: ['admin'] }))
      })
      .use(middleware.auth())
  })
  .prefix('/api')
