import db from '@adonisjs/lucid/services/db'
import type { LoanStatus } from '#models/loan'

const LOAN_STATUSES: LoanStatus[] = ['pending', 'approved', 'rejected', 'returned']

export default class DashboardController {
  /** GET /api/dashboard — administrators only. */
  async show() {
    const [books, users, loanRows, suggestions] = await Promise.all([
      db.from('books').count('* as total').sum('copies as copies').first(),
      db.from('users').select('role').count('* as total').groupBy('role'),
      db.from('loans').select('status').count('* as total').groupBy('status'),
      db
        .from('book_suggestions')
        .where('status', 'pending')
        .countDistinct('external_key as total')
        .first(),
    ])

    const loans = Object.fromEntries(LOAN_STATUSES.map((status) => [status, 0])) as Record<
      LoanStatus,
      number
    >
    for (const row of loanRows) {
      loans[row.status as LoanStatus] = Number(row.total)
    }

    const totalCopies = Number(books?.copies ?? 0)

    return {
      books: Number(books?.total ?? 0),
      totalCopies,
      availableCopies: totalCopies - loans.approved,
      students: Number(users.find((row) => row.role === 'student')?.total ?? 0),
      admins: Number(users.find((row) => row.role === 'admin')?.total ?? 0),
      pendingSuggestions: Number(suggestions?.total ?? 0),
      loans,
    }
  }
}
