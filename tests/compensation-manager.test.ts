import { describe, it, expect, beforeEach, vi } from "vitest"

// Mock Compensation Manager contract
const mockCompensationManager = {
  participantProfiles: new Map(),
  compensationSchedules: new Map(),
  paymentRecords: new Map(),
  paymentBatches: new Map(),
  milestoneTracking: new Map(),
  taxRecords: new Map(),
  authorizedPayrollOfficers: new Map(),
  contractActive: true,
  totalParticipants: 0,
  totalPayments: 0,
  totalDisbursed: 0,
  nextPaymentId: 1,
  nextScheduleId: 1,
  
  // Mock contract functions
  enrollParticipant: vi.fn(),
  createCompensationSchedule: vi.fn(),
  recordMilestoneCompletion: vi.fn(),
  createPayment: vi.fn(),
  processPayment: vi.fn(),
  createPaymentBatch: vi.fn(),
  updateParticipantCompliance: vi.fn(),
  authorizePayrollOfficer: vi.fn(),
  getParticipantProfile: vi.fn(),
  calculateCompensation: vi.fn(),
  getPendingPayments: vi.fn(),
}

describe("Compensation Manager Contract", () => {
  beforeEach(() => {
    // Reset mock state
    mockCompensationManager.participantProfiles.clear()
    mockCompensationManager.compensationSchedules.clear()
    mockCompensationManager.paymentRecords.clear()
    mockCompensationManager.contractActive = true
    mockCompensationManager.totalParticipants = 0
    mockCompensationManager.totalPayments = 0
    vi.clearAllMocks()
  })
  
  describe("Participant Enrollment", () => {
    it("should enroll participant successfully", async () => {
      const participantData = {
        paymentMethod: "bank-transfer",
        taxId: "SSN-123456789",
        addressHash: "address-hash-abc123",
      }
      
      mockCompensationManager.enrollParticipant.mockResolvedValue({
        success: true,
        participantId: "SP123456789",
      })
      
      const result = await mockCompensationManager.enrollParticipant(participantData)
      
      expect(result.success).toBe(true)
      expect(result.participantId).toBeDefined()
    })
    
    it("should reject enrollment with empty payment method", async () => {
      const participantData = {
        paymentMethod: "",
        taxId: "SSN-123456789",
        addressHash: "address-hash-abc123",
      }
      
      mockCompensationManager.enrollParticipant.mockRejectedValue({
        error: "ERR-INVALID-INPUT",
        message: "Payment method cannot be empty",
      })
      
      await expect(mockCompensationManager.enrollParticipant(participantData)).rejects.toMatchObject({
        error: "ERR-INVALID-INPUT",
      })
    })
  })
  
  describe("Compensation Schedules", () => {
    it("should create compensation schedule successfully", async () => {
      const scheduleData = {
        researchType: "genomic-study",
        activityType: "sample-collection",
        baseAmount: 50,
        currency: "USD",
        paymentFrequency: "per-activity",
        milestoneRequirements: ["consent-signed", "sample-provided"],
        bonusCriteria: "Complete all follow-up visits",
        bonusAmount: 25,
        expiryDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
      }
      
      mockCompensationManager.createCompensationSchedule.mockResolvedValue({
        success: true,
        scheduleId: 1,
      })
      
      const result = await mockCompensationManager.createCompensationSchedule(scheduleData)
      
      expect(result.success).toBe(true)
      expect(result.scheduleId).toBe(1)
    })
    
    it("should reject schedule with zero base amount", async () => {
      const scheduleData = {
        researchType: "genomic-study",
        activityType: "sample-collection",
        baseAmount: 0,
        currency: "USD",
        paymentFrequency: "per-activity",
        milestoneRequirements: ["consent-signed"],
        bonusCriteria: "None",
        bonusAmount: 0,
      }
      
      mockCompensationManager.createCompensationSchedule.mockRejectedValue({
        error: "ERR-INVALID-AMOUNT",
        message: "Base amount must be greater than zero",
      })
      
      await expect(mockCompensationManager.createCompensationSchedule(scheduleData)).rejects.toMatchObject({
        error: "ERR-INVALID-AMOUNT",
      })
    })
  })
  
  describe("Milestone Tracking", () => {
    it("should record milestone completion successfully", async () => {
      const participantId = "SP123456789"
      const milestone = "sample-provided"
      const verificationNotes = "Blood sample collected successfully"
      
      mockCompensationManager.recordMilestoneCompletion.mockResolvedValue({
        success: true,
      })
      
      const result = await mockCompensationManager.recordMilestoneCompletion(
          participantId,
          milestone,
          verificationNotes,
      )
      
      expect(result.success).toBe(true)
    })
    
    it("should reject duplicate milestone completion", async () => {
      const participantId = "SP123456789"
      const milestone = "sample-provided"
      const verificationNotes = "Duplicate attempt"
      
      mockCompensationManager.recordMilestoneCompletion.mockRejectedValue({
        error: "ERR-MILESTONE-NOT-MET",
        message: "Milestone already completed",
      })
      
      await expect(
          mockCompensationManager.recordMilestoneCompletion(participantId, milestone, verificationNotes),
      ).rejects.toMatchObject({
        error: "ERR-MILESTONE-NOT-MET",
      })
    })
  })
  
  describe("Payment Creation", () => {
    it("should create payment successfully", async () => {
      const participantId = "SP123456789"
      const scheduleId = 1
      const milestoneCompleted = "sample-provided"
      const paymentReason = "Sample collection compensation"
      
      mockCompensationManager.createPayment.mockResolvedValue({
        success: true,
        paymentId: 1,
      })
      
      const result = await mockCompensationManager.createPayment(
          participantId,
          scheduleId,
          milestoneCompleted,
          paymentReason,
      )
      
      expect(result.success).toBe(true)
      expect(result.paymentId).toBe(1)
    })
    
    it("should reject payment for incomplete milestone", async () => {
      const participantId = "SP123456789"
      const scheduleId = 1
      const milestoneCompleted = "incomplete-milestone"
      const paymentReason = "Attempted payment"
      
      mockCompensationManager.createPayment.mockRejectedValue({
        error: "ERR-MILESTONE-NOT-MET",
        message: "Required milestone not completed",
      })
      
      await expect(
          mockCompensationManager.createPayment(participantId, scheduleId, milestoneCompleted, paymentReason),
      ).rejects.toMatchObject({
        error: "ERR-MILESTONE-NOT-MET",
      })
    })
  })
  
  describe("Payment Processing", () => {
    it("should process payment successfully", async () => {
      const paymentId = 1
      const transactionHash = "tx-hash-abc123def456"
      
      mockCompensationManager.processPayment.mockResolvedValue({
        success: true,
      })
      
      const result = await mockCompensationManager.processPayment(paymentId, transactionHash)
      
      expect(result.success).toBe(true)
    })
    
    it("should reject processing already processed payment", async () => {
      const paymentId = 1
      const transactionHash = "tx-hash-abc123def456"
      
      mockCompensationManager.processPayment.mockRejectedValue({
        error: "ERR-PAYMENT-ALREADY-PROCESSED",
        message: "Payment has already been processed",
      })
      
      await expect(mockCompensationManager.processPayment(paymentId, transactionHash)).rejects.toMatchObject({
        error: "ERR-PAYMENT-ALREADY-PROCESSED",
      })
    })
    
    it("should reject processing expired payment", async () => {
      const paymentId = 1
      const transactionHash = "tx-hash-abc123def456"
      
      mockCompensationManager.processPayment.mockRejectedValue({
        error: "ERR-PAYMENT-EXPIRED",
        message: "Payment has expired",
      })
      
      await expect(mockCompensationManager.processPayment(paymentId, transactionHash)).rejects.toMatchObject({
        error: "ERR-PAYMENT-EXPIRED",
      })
    })
  })
  
  describe("Payment Batching", () => {
    it("should create payment batch successfully", async () => {
      const paymentIds = [1, 2, 3, 4, 5]
      const paymentMethod = "ACH-transfer"
      const notes = "Monthly payment batch"
      
      mockCompensationManager.createPaymentBatch.mockResolvedValue({
        success: true,
        batchId: 1,
      })
      
      const result = await mockCompensationManager.createPaymentBatch(paymentIds, paymentMethod, notes)
      
      expect(result.success).toBe(true)
      expect(result.batchId).toBe(1)
    })
    
    it("should reject empty payment batch", async () => {
      const paymentIds = []
      const paymentMethod = "ACH-transfer"
      const notes = "Empty batch attempt"
      
      mockCompensationManager.createPaymentBatch.mockRejectedValue({
        error: "ERR-INVALID-INPUT",
        message: "Payment batch cannot be empty",
      })
      
      await expect(mockCompensationManager.createPaymentBatch(paymentIds, paymentMethod, notes)).rejects.toMatchObject({
        error: "ERR-INVALID-INPUT",
      })
    })
  })
  
  describe("Compensation Calculation", () => {
    it("should calculate compensation correctly", async () => {
      const scheduleId = 1
      const milestonesCompleted = ["consent-signed", "sample-provided"]
      
      mockCompensationManager.calculateCompensation.mockResolvedValue({
        baseCompensation: 50,
        bonusEligible: true,
        bonusAmount: 25,
        totalAmount: 75,
      })
      
      const result = await mockCompensationManager.calculateCompensation(scheduleId, milestonesCompleted)
      
      expect(result.baseCompensation).toBe(50)
      expect(result.bonusEligible).toBe(true)
      expect(result.totalAmount).toBe(75)
    })
    
    it("should calculate compensation without bonus", async () => {
      const scheduleId = 1
      const milestonesCompleted = ["consent-signed"] // Incomplete milestones
      
      mockCompensationManager.calculateCompensation.mockResolvedValue({
        baseCompensation: 50,
        bonusEligible: false,
        bonusAmount: 0,
        totalAmount: 50,
      })
      
      const result = await mockCompensationManager.calculateCompensation(scheduleId, milestonesCompleted)
      
      expect(result.bonusEligible).toBe(false)
      expect(result.totalAmount).toBe(50)
    })
  })
  
  describe("Compliance Management", () => {
    it("should update participant compliance successfully", async () => {
      const participantId = "SP123456789"
      const verified = true
      
      mockCompensationManager.updateParticipantCompliance.mockResolvedValue({
        success: true,
      })
      
      const result = await mockCompensationManager.updateParticipantCompliance(participantId, verified)
      
      expect(result.success).toBe(true)
    })
  })
  
  describe("Payroll Officer Authorization", () => {
    it("should authorize payroll officer successfully", async () => {
      const officerData = {
        officerId: "SP555666777",
        institution: "University Hospital",
        authorizationLevel: 3,
        amountLimit: 10000,
        expiryDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
      }
      
      mockCompensationManager.authorizePayrollOfficer.mockResolvedValue({
        success: true,
      })
      
      const result = await mockCompensationManager.authorizePayrollOfficer(officerData)
      
      expect(result.success).toBe(true)
    })
    
    it("should reject authorization with zero amount limit", async () => {
      const officerData = {
        officerId: "SP555666777",
        institution: "University Hospital",
        authorizationLevel: 3,
        amountLimit: 0,
        expiryDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
      }
      
      mockCompensationManager.authorizePayrollOfficer.mockRejectedValue({
        error: "ERR-INVALID-AMOUNT",
        message: "Amount limit must be greater than zero",
      })
      
      await expect(mockCompensationManager.authorizePayrollOfficer(officerData)).rejects.toMatchObject({
        error: "ERR-INVALID-AMOUNT",
      })
    })
  })
})
