import { DateTime } from 'luxon'
import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import Book from '#models/book'
import Loan, { ACTIVE_LOAN_STATUSES, LOAN_PERIOD_DAYS } from '#models/loan'
import type { LoanStatus } from '#models/loan'
import LibraryException from '#exceptions/library_exception'

type LoanDecision = Extract<LoanStatus, 'approved' | 'rejected' | 'returned'>

/** The status a loan must have before it can move to each new status. */
const REQUIRED_STATUS: Record<LoanDecision, LoanStatus> = {
  approved: 'pending',
  rejected: 'pending',
  returned: 'approved',
}

export default class LoanService {
  /**
   * Creates a pending loan. A student can only have one active
   * (pending or approved) loan per book.
   */
  async request(userId: number, bookId: number): Promise<Loan> {
    return db.transaction(async (trx) => {
      const book = await Book.query({ client: trx }).where('id', bookId).forUpdate().first()
      if (!book) {
        throw LibraryException.notFound('Book not found')
      }

      const activeLoan = await Loan.query({ client: trx })
        .where('user_id', userId)
        .where('book_id', bookId)
        .whereIn('status', ACTIVE_LOAN_STATUSES)
        .first()
      if (activeLoan) {
        throw LibraryException.conflict('Active request already exists')
      }

      return Loan.create({ userId, bookId, status: 'pending' }, { client: trx })
    })
  }

  /**
   * Approves, rejects or registers the return of a loan.
   * The book row is locked first so two approvals can never
   * lend more copies than the library owns.
   */
  async decide(loanId: number, decision: LoanDecision): Promise<Loan> {
    return db.transaction(async (trx) => {
      const current = await Loan.query({ client: trx }).where('id', loanId).first()
      if (!current) {
        throw LibraryException.notFound('Loan not found')
      }

      // Always lock in the same order (book, then loan) to avoid deadlocks.
      const book = await Book.query({ client: trx })
        .where('id', current.bookId)
        .forUpdate()
        .firstOrFail()
      const loan = await Loan.query({ client: trx }).where('id', loanId).forUpdate().firstOrFail()

      if (loan.status !== REQUIRED_STATUS[decision]) {
        throw LibraryException.conflict(`Invalid loan transition: ${loan.status} to ${decision}`)
      }

      if (decision === 'approved') {
        const approvedCount = await this.countApproved(book.id, trx)
        if (approvedCount >= book.copies) {
          throw LibraryException.conflict('No copies available')
        }
        loan.dueAt = DateTime.now().plus({ days: LOAN_PERIOD_DAYS })
      }

      if (decision === 'returned') {
        loan.returnedAt = DateTime.now()
      }

      loan.status = decision
      loan.useTransaction(trx)
      await loan.save()

      return loan
    })
  }

  private async countApproved(bookId: number, trx: TransactionClientContract) {
    const rows = await Loan.query({ client: trx })
      .where('book_id', bookId)
      .where('status', 'approved')
      .forUpdate()
      .select('id')

    return rows.length
  }
}
