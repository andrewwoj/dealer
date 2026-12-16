module TitleTransfersHelper
  def title_transfer_status_label(status)
    {
      'pending_requirements' => 'Pending Requirements',
      'compliant' => 'Compliant — Ready to Complete',
      'completed' => 'Completed'
    }.fetch(status.to_s, status.to_s.humanize)
  end

  def title_transfer_status_badge_class(status)
    case status.to_s
    when 'completed' then 'transfer-badge transfer-badge-completed'
    when 'compliant' then 'transfer-badge transfer-badge-compliant'
    else 'transfer-badge transfer-badge-pending'
    end
  end

  def rule_check_badge_label(status)
    case status.to_s
    when 'passed' then 'Pass'
    when 'failed' then 'Missing'
    else 'N/A'
    end
  end

  def rule_check_badge_class(status)
    case status.to_s
    when 'passed' then 'rule-badge rule-badge-passed'
    when 'failed' then 'rule-badge rule-badge-failed'
    else 'rule-badge rule-badge-na'
    end
  end

  def format_fee_cents(cents, currency_code = 'USD')
    amount = format('%.2f', cents.to_i / 100.0)
    "$#{amount} #{currency_code}"
  end

  def electronic_filing_label(mode)
    {
      'mandatory' => 'Mandatory Electronic (ETR/ELT)',
      'optional' => 'Optional Electronic / Paper',
      'paper_only' => 'Paper / County Clerk Filing'
    }.fetch(mode.to_s, mode.to_s.humanize)
  end
end
