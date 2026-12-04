import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import Loan from '#models/loan'
import LoanService from '#services/loan_service'
import { requestLoanValidator } from '#validators/loan'

const MAX_ROWS = 200

@inject()
export default class LoansController {
  constructor(protected loans: LoanService) {}

  /** POST /api/loans — students only. */
  async store({ auth, request, response }: HttpContext) {
    const { bookId } = await request.validateUsing(requestLoanValidator)
    const loan = await this.loans.request(auth.getUserOrFail().id, bookId)

    await loan.load('book')
    return response.created(loan)
  }

  /** GET /api/loans/me — the signed-in user's own history. */
  async myLoans({ auth }: HttpContext) {
    return Loan.query()
      .where('user_id', auth.getUserOrFail().id)
      .preload('book')
      .orderBy('id', 'desc')
      .limit(MAX_ROWS)
  }

  /** GET /api/loans — administrators only. */
  async index() {
    return Loan.query().preload('book').preload('user').orderBy('id', 'desc').limit(MAX_ROWS)
  }

  /** PATCH /api/loans/:id/approve */
  async approve({ params }: HttpContext) {
    return this.loans.decide(Number(params.id), 'approved')
  }

  /** PATCH /api/loans/:id/reject */
  async reject({ params }: HttpContext) {
    return this.loans.decide(Number(params.id), 'rejected')
  }

  /** POST /api/loans/:id/return */
  async markReturned({ params }: HttpContext) {
    return this.loans.decide(Number(params.id), 'returned')
  }
}
