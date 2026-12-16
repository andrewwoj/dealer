$(document).on('ready turbolinks:load', function() {
  var $jurisdiction = $('#title_transfer_jurisdiction_code');
  var $panel = $('#jurisdiction-rules-panel');
  var $vehicleSelect = $('#title_transfer_vehicle_id');
  var $hasLien = $('#title_transfer_has_lien');
  var $lienGroup = $('#lienholder-name-group');

  if (!$jurisdiction.length) { return; }

  function escapeHtml(text) {
    return String(text || '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function formatFee(cents, currency) {
    return '$' + (Number(cents || 0) / 100).toFixed(2) + ' ' + escapeHtml(currency || 'USD');
  }

  function filingLabel(mode) {
    if (mode === 'mandatory') { return 'Mandatory Electronic (ETR/ELT)'; }
    if (mode === 'optional') { return 'Optional Electronic / Paper'; }
    return 'Paper / County Clerk Filing';
  }

  var $form = $('#title-transfer-form');
  var $submitBtn = $('#title-transfer-submit');
  var $missingWarning = $('#missing-documents-warning');
  var $titleTypeSelect = $('#title_transfer_title_type');
  var originalVehicleId = String($vehicleSelect.attr('data-original-vehicle-id') || '');

  function isVehicleChanged() {
    return originalVehicleId !== '' && String($vehicleSelect.val() || '') !== originalVehicleId;
  }

  function syncOwnershipBox() {
    var $box = $('[data-ownership-box="true"]');
    if (!$box.length) { return; }
    var isExisting = $titleTypeSelect.val() === 'existing_title';
    var docType = isExisting ? 'existing_title_document' : 'mso_document';
    var hasExisting = !isVehicleChanged() && (isExisting ? ($box.attr('data-has-existing-title') === 'true') : ($box.attr('data-has-mso') === 'true'));
    var $input = $box.find('[data-doc-upload-input]');
    var $label = $box.find('.checklist-upload-label');

    var previousType = $box.attr('data-doc-type');
    if (previousType && previousType !== docType) {
      $input.val('');
    }
    $box.attr('data-doc-type', docType);
    $box.attr('data-has-existing', hasExisting ? 'true' : 'false');
    $input.attr('name', 'title_transfer[uploaded_documents][' + docType + ']');
    $input.attr('id', 'doc_upload_' + docType);
    $label.attr('for', 'doc_upload_' + docType);
  }

  function isRowRequired($row, rule) {
    var flag = $row.data('rule-flag');
    if (flag === 'always') { return true; }
    if (flag === 'has_lien') { return $hasLien.is(':checked'); }
    return !!(rule && rule[flag]);
  }

  function validateRequiredUploads(rule) {
    syncOwnershipBox();
    var missing = [];
    var hasJurisdiction = !!$jurisdiction.val();
    var vehicleChanged = isVehicleChanged();

    $('.checklist-upload-box').each(function() {
      var $row = $(this);
      var required = isRowRequired($row, rule);
      var $input = $row.find('[data-doc-upload-input]');
      var hasExisting = !vehicleChanged && ($row.attr('data-has-existing') === 'true');
      var hasSelectedFile = $input.length && $input[0].files && $input[0].files.length > 0;
      var satisfied = hasExisting || hasSelectedFile;

      if (hasJurisdiction && required && !satisfied) {
        $row.addClass('checklist-upload-missing');
        $input.prop('required', true);
        var labelText = $row.find('[data-title-application-label]').text().trim() ||
          $row.find('[data-doc-box-label]').text().trim();
        missing.push(labelText);
      } else {
        $row.removeClass('checklist-upload-missing');
        $input.prop('required', false);
      }
    });

    if (hasJurisdiction && missing.length > 0) {
      $missingWarning
        .html('<strong>Required documents missing (' + missing.length + '):</strong> Upload all required documents above before proceeding — ' + escapeHtml(missing.join(', ')) + '.')
        .show();
      $submitBtn.prop('disabled', true);
      return false;
    }

    $missingWarning.hide().empty();
    $submitBtn.prop('disabled', false);
    return true;
  }

  function updateChecklistBadges(rule) {
    var hasLien = $hasLien.is(':checked');
    if (rule && rule.required_forms && rule.required_forms.length) {
      $('[data-title-application-label]').text(rule.name + ' Title Application (' + rule.required_forms[0] + ')');
    } else if (rule) {
      $('[data-title-application-label]').text(rule.name + ' Title Application');
    } else {
      $('[data-title-application-label]').text('State / Provincial Title Application');
    }

    $('[data-rule-flag]').each(function() {
      var $row = $(this);
      var flag = $row.data('rule-flag');
      var $badge = $row.find('[data-flag-badge]');
      if (!$badge.length) { return; }

      var required = false;
      if (flag === 'has_lien') {
        required = hasLien;
      } else if (rule) {
        required = !!rule[flag];
      }

      if (!rule && flag !== 'has_lien') {
        $badge.text('').removeClass('checklist-tag-req checklist-tag-opt');
      } else if (required) {
        $badge.text('Required').removeClass('checklist-tag-opt').addClass('checklist-tag-req');
      } else {
        $badge.text('Not required').removeClass('checklist-tag-req').addClass('checklist-tag-opt');
      }
    });

    validateRequiredUploads(rule);
  }

  function renderRulePanel(rule) {
    var formsHtml = (rule.required_forms || []).map(function(f) {
      return '<li>' + escapeHtml(f) + '</li>';
    }).join('');

    var docsHtml = (rule.required_documents || []).map(function(doc) {
      return '<li>' + escapeHtml(doc.label) + '</li>';
    }).join('');

    var tempTag = rule.temporary_tag_days > 0
      ? rule.temporary_tag_days + ' days'
      : 'None (direct registration)';

    var pills = [
      { label: 'Notarization', req: rule.notarization_required },
      { label: 'VIN Inspection', req: rule.vin_inspection_required },
      { label: 'Safety Inspection', req: rule.safety_inspection_required },
      { label: 'Proof of Insurance', req: rule.proof_of_insurance_required }
    ];

    var pillsHtml = pills.map(function(p) {
      return '<li class="rule-pill ' + (p.req ? 'rule-pill-req' : 'rule-pill-opt') + '">' +
        escapeHtml(p.label) + ': ' + (p.req ? 'Required' : 'Not required') + '</li>';
    }).join('');

    if (rule.customs_riv_required) {
      pillsHtml += '<li class="rule-pill rule-pill-req">Canada Customs / RIV Form 1: Required</li>';
    }
    if (rule.emissions_ev_exempt) {
      pillsHtml += '<li class="rule-pill rule-pill-exempt">EV Emissions: Exempt</li>';
    }

    var html =
      '<p class="eyebrow">Governing ruleset</p>' +
      '<h3>' + escapeHtml(rule.name) + ' (' + escapeHtml(rule.code) + ')</h3>' +
      '<p class="muted">' + escapeHtml(rule.agency) + '</p>' +
      '<dl class="vehicle-specs">' +
        '<div><dt>Country</dt><dd>' + escapeHtml(rule.country_name) + '</dd></div>' +
        '<div><dt>Filing Window</dt><dd>' + escapeHtml(rule.filing_deadline_days) + ' ' + (rule.filing_deadline_unit === 'business_days' ? 'business' : 'calendar') + ' days</dd></div>' +
        '<div><dt>Filing Mode</dt><dd>' + escapeHtml(filingLabel(rule.electronic_filing)) + '</dd></div>' +
        '<div><dt>Base Title Fee</dt><dd>' + formatFee(rule.title_fee_cents, rule.currency_code) + '</dd></div>' +
        '<div><dt>Temp Tag</dt><dd>' + escapeHtml(tempTag) + '</dd></div>' +
      '</dl>' +
      '<div class="rule-preview-section">' +
        '<p class="eyebrow">Key dealer requirements</p>' +
        '<ul class="rule-pill-list">' + pillsHtml + '</ul>' +
      '</div>' +
      '<div class="rule-preview-section">' +
        '<p class="eyebrow">Required document uploads</p>' +
        '<ul class="rule-forms-list">' + docsHtml + '</ul>' +
        '<p class="muted small">Upload these required documents on the transfer workspace before completing.</p>' +
      '</div>' +
      '<div class="rule-preview-section">' +
        '<p class="eyebrow">Required forms</p>' +
        '<ul class="rule-forms-list">' + formsHtml + '</ul>' +
      '</div>' +
      '<p class="muted small">' + escapeHtml(rule.notes) + '</p>';

    $panel.html(html);
  }

  var currentRule = null;

  function fetchRule(code) {
    if (!code) {
      currentRule = null;
      updateChecklistBadges(null);
      return;
    }
    var template = $panel.data('rules-url-template');
    if (!template) { return; }
    var url = template.replace('__CODE__', encodeURIComponent(code));
    var query = $.param({
      title_type: $('#title_transfer_title_type').val() || 'mso',
      has_lien: $hasLien.is(':checked') ? '1' : '0'
    });
    $.getJSON(url + '?' + query).done(function(rule) {
      currentRule = rule;
      renderRulePanel(rule);
      updateChecklistBadges(rule);
    });
  }

  $jurisdiction.on('change', function() {
    fetchRule($(this).val());
  });

  $('#title_transfer_title_type').on('change', function() {
    syncOwnershipBox();
    if ($jurisdiction.val()) {
      fetchRule($jurisdiction.val());
    } else {
      validateRequiredUploads(currentRule);
    }
  });

  $(document).on('change', '[data-doc-upload-input]', function() {
    validateRequiredUploads(currentRule);
  });

  $form.on('submit', function(e) {
    if (!validateRequiredUploads(currentRule)) {
      e.preventDefault();
    }
  });

  syncOwnershipBox();

  if ($jurisdiction.val()) {
    fetchRule($jurisdiction.val());
  } else {
    validateRequiredUploads(null);
  }

  $hasLien.on('change', function() {
    if ($(this).is(':checked')) {
      $lienGroup.show();
    } else {
      $lienGroup.hide();
    }
    if ($jurisdiction.val()) {
      fetchRule($jurisdiction.val());
    } else {
      updateChecklistBadges(currentRule);
    }
  });

  $vehicleSelect.on('change', function() {
    var $opt = $(this).find('option:selected');
    var price = $opt.attr('data-price');
    var mileage = $opt.attr('data-mileage');
    var titleType = $opt.attr('data-title-type');
    $('#title_transfer_sale_price').val(price || '');
    $('#title_transfer_odometer_reading').val(mileage || '');
    $('.checklist-upload-box [data-doc-upload-input]').val('');
    if (titleType) {
      $('#title_transfer_title_type').val(titleType).trigger('change');
    } else {
      validateRequiredUploads(currentRule);
    }
  });
});
