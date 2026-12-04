// ─────────────────────────────────────────────────────────────────────────────
// Smart Seat Control System — Component Life-Cycle Diagnostic Report
// Heavy Commercial Vehicle · one-click PDF download
//
// Builds a formal service-grade .pdf from live Operator Dashboard data and
// downloads it directly (no print dialog) using jsPDF + jspdf-autotable.
//
// Install once (Vite then bundles them so it works offline):
//   npm install jspdf jspdf-autotable
// ─────────────────────────────────────────────────────────────────────────────

import { jsPDF } from "jspdf";
import autoTable from "jspdf-autotable";

// ── Status thresholds — kept identical to the Operator Dashboard cards ──
function statusFor(percent) {
  if (percent >= 90) return { label: "CRITICAL", rgb: [220, 38, 38] };
  if (percent >= 70) return { label: "WARNING", rgb: [217, 119, 6] };
  if (percent >= 40) return { label: "MODERATE", rgb: [37, 99, 235] };
  return { label: "HEALTHY", rgb: [5, 150, 105] };
}

const SEVERITY_ORDER = { CRITICAL: 0, WARNING: 1, MODERATE: 2, HEALTHY: 3 };

function normalizePercent(raw) {
  const v = Number(raw) || 0;
  return Math.min(v > 1 ? v : v * 100, 100);
}

function toFiniteNumber(v) {
  const n = Number(v);
  return Number.isFinite(n) ? n : null;
}

function subsystemOf(name) {
  const n = String(name || "").toLowerCase();
  if (/suspen/.test(n)) return "Suspension Control";
  if (/(lumbar|\blum\b)/.test(n)) return "Lumbar Control";
  if (/(climate|heater|fan|thermal|temp)/.test(n)) return "Climate Control";
  return "Other Components";
}

function buildComponentRows(lifecycleData) {
  if (!Array.isArray(lifecycleData)) return [];
  return lifecycleData.map((item, i) => {
    const limit = toFiniteNumber(item.lifecycleLimit);
    const remaining = toFiniteNumber(item.remainingLifecycle);

    let operated = null;
    if (limit != null && remaining != null) operated = Math.max(0, limit - remaining);
    else if (toFiniteNumber(item.usage) != null) operated = toFiniteNumber(item.usage);

    // Used % is derived from actual operated cycles against the rated limit
    // (reliable). We only fall back to the reported percent when counts are
    // missing — this avoids a value of 1 used cycle being misread as 100%.
    let usedPercent;
    if (limit != null && limit > 0 && operated != null) {
      usedPercent = Math.min(100, Math.max(0, (operated / limit) * 100));
    } else {
      usedPercent = normalizePercent(item.lifecycleUsedPercent);
    }

    const remainingPercent =
      limit != null && limit > 0 && remaining != null
        ? Math.max(0, Math.round((remaining / limit) * 1000) / 10)
        : Math.max(0, Math.round((100 - usedPercent) * 10) / 10);

    return {
      key: item.componentId || item.id || `CMP-${String(i + 1).padStart(2, "0")}`,
      name: item.name || item.component || `Component ${i + 1}`,
      subsystem: subsystemOf(item.name || item.component),
      ratedLife: limit,
      operated: operated != null ? operated : item.usage ?? null,
      remaining,
      remainingPercent,
      usedPercent,
      status: statusFor(usedPercent),
    };
  });
}

function buildActuationRows(stats) {
  if (!stats || typeof stats !== "object") return [];
  const s = stats;
  const num = (v) => Number(v) || 0;
  const rows = [];

  const sCompOn = num(s.suspension?.compressorOn);
  const sCompOff = num(s.suspension?.compressorOff);
  const sValveOn = num(s.suspension?.valveOn);
  const sValveOff = num(s.suspension?.valveOff);
  rows.push(["Suspension", "Compressor", sCompOn, sCompOff, sCompOn + sCompOff]);
  rows.push(["Suspension", "Solenoid Valve", sValveOn, sValveOff, sValveOn + sValveOff]);

  const lCompOn = num(s.lumbar?.compressorOn);
  const lCompOff = num(s.lumbar?.compressorOff);
  const v2On = num(s.lumbar?.valve2On);
  const v2Off = num(s.lumbar?.valve2Off);
  const v3On = num(s.lumbar?.valve3On);
  const v3Off = num(s.lumbar?.valve3Off);
  rows.push(["Lumbar", "Compressor", lCompOn, lCompOff, lCompOn + lCompOff]);
  rows.push(["Lumbar", "Valve 2", v2On, v2Off, v2On + v2Off]);
  rows.push(["Lumbar", "Valve 3", v3On, v3Off, v3On + v3Off]);

  const fanOn = num(s.fan?.on);
  const fanOff = num(s.fan?.off);
  rows.push(["Climate", "Circulation Fan", fanOn, fanOff, fanOn + fanOff]);

  const hHigh = num(s.heater?.highCount);
  const hLow = num(s.heater?.lowCount);
  rows.push(["Climate", "Heater – High", hHigh, "—", hHigh]);
  rows.push(["Climate", "Heater – Low", hLow, "—", hLow]);

  return rows;
}

function fmt(v) {
  if (v == null || v === "") return "—";
  return `${v}`;
}

function reportId(userDetails) {
  const idPart = String(userDetails?.id ?? userDetails?.operatorId ?? "000").padStart(4, "0");
  const stamp = new Date().toISOString().slice(0, 10).replace(/-/g, "");
  return `CSMS-SEAT-DIAG-${stamp}-${idPart}`;
}

// Prioritized maintenance actions derived from severity.
function buildActions(rows) {
  const map = {
    CRITICAL: { pr: "P1", tag: "Immediate", action: "Replace actuator without delay; inspect wiring and mechanical linkage before return to service." },
    WARNING: { pr: "P2", tag: "Scheduled", action: "Plan replacement at the next scheduled maintenance interval; monitor for degradation." },
    MODERATE: { pr: "P3", tag: "Monitor", action: "Within normal wear band. Continue routine monitoring; no immediate action required." },
  };
  return rows
    .filter((r) => r.status.label !== "HEALTHY")
    .sort((a, b) => SEVERITY_ORDER[a.status.label] - SEVERITY_ORDER[b.status.label])
    .map((r) => {
      const m = map[r.status.label];
      return [`${m.pr} · ${m.tag}`, r.name, r.status.label, m.action];
    });
}

// ── Palette ──
const C = {
  navy: [17, 33, 58],
  navy2: [30, 51, 84],
  teal: [17, 155, 142],
  slate: [51, 65, 85],
  muted: [100, 116, 139],
  faint: [148, 163, 184],
  line: [222, 228, 236],
  track: [228, 232, 238],
  tileBg: [247, 249, 252],
  headBg: [238, 242, 247],
  zebra: [249, 250, 252],
  white: [255, 255, 255],
};

function generatePdf(payload = {}) {
  const { userDetails, stats, lifecycleData } = payload;

  const rows = buildComponentRows(lifecycleData);
  const actuationRows = buildActuationRows(stats);

  const counts = rows.reduce((acc, r) => {
    acc[r.status.label] = (acc[r.status.label] || 0) + 1;
    return acc;
  }, {});
  const totalOperated = rows.reduce((s, r) => s + (typeof r.operated === "number" ? r.operated : 0), 0);
  const totalActuation = actuationRows.reduce((s, r) => s + (r[4] || 0), 0);

  const now = new Date();
  const dateStr = now.toLocaleString(undefined, {
    year: "numeric", month: "short", day: "2-digit", hour: "2-digit", minute: "2-digit",
  });
  const rid = reportId(userDetails);

  const doc = new jsPDF({ unit: "pt", format: "a4" });
  const pageW = doc.internal.pageSize.getWidth();
  const pageH = doc.internal.pageSize.getHeight();
  const M = 40;
  const contentW = pageW - M * 2;
  let y = M;

  const setFill = (rgb) => doc.setFillColor(rgb[0], rgb[1], rgb[2]);
  const setText = (rgb) => doc.setTextColor(rgb[0], rgb[1], rgb[2]);
  const setDraw = (rgb) => doc.setDrawColor(rgb[0], rgb[1], rgb[2]);
  const ensure = (needed) => {
    if (y + needed > pageH - 54) { doc.addPage(); y = 58; }
  };

  // ══ Header band ══
  const bandH = 74;
  setFill(C.navy);
  doc.rect(M, y, contentW, bandH, "F");
  setFill(C.teal);
  doc.rect(M, y, 5, bandH, "F");
  setText(C.teal);
  doc.setFont("helvetica", "bold");
  doc.setFontSize(8);
  doc.text("SMART SEAT CONTROL SYSTEM", M + 16, y + 20);
  setText(C.white);
  doc.setFontSize(17);
  doc.text("Component Life-Cycle Diagnostic Report", M + 16, y + 41);
  doc.setFont("helvetica", "normal");
  doc.setFontSize(8.5);
  setText([196, 208, 224]);
  doc.text("Heavy Commercial Vehicle  ·  Seat Control Unit (SCU-V2)", M + 16, y + 57);
  // Right tag
  setText([150, 170, 195]);
  doc.setFont("helvetica", "bold");
  doc.setFontSize(7.5);
  doc.text("DIAGNOSTIC REPORT", M + contentW - 16, y + 20, { align: "right" });
  doc.setFont("helvetica", "normal");
  doc.setFontSize(7.5);
  setText([196, 208, 224]);
  doc.text(rid, M + contentW - 16, y + 34, { align: "right" });
  doc.text(dateStr, M + contentW - 16, y + 46, { align: "right" });
  y += bandH + 16;

  // ══ Document control box ══
  const meta = [
    ["Report ID", rid],
    ["Date / Time", dateStr],
    ["Operator", `${userDetails?.name || "—"}${userDetails?.username ? " (" + userDetails.username + ")" : ""}`],
    ["Operator ID", String(userDetails?.id ?? userDetails?.operatorId ?? "—")],
    ["Seat Type", "MSG-97"],
    ["ECU / Module", "Seat Control Unit – SCU-V2"],
    ["Report Type", "Component Life-Cycle Diagnostic (Live)"],
    ["Classification", "Confidential – Internal Use"],
  ];
  const metaRows = Math.ceil(meta.length / 2);
  const metaRowH = 15;
  const boxH = metaRows * metaRowH + 12;
  setDraw(C.line);
  setFill(C.tileBg);
  doc.setLineWidth(0.7);
  doc.roundedRect(M, y, contentW, boxH, 4, 4, "FD");
  const colW = contentW / 2;
  doc.setFontSize(8);
  for (let i = 0; i < meta.length; i++) {
    const col = i % 2;
    const line = Math.floor(i / 2);
    const x = M + 12 + col * colW;
    const ry = y + 10 + line * metaRowH;
    setText(C.muted);
    doc.setFont("helvetica", "normal");
    doc.text(String(meta[i][0]).toUpperCase(), x, ry);
    setText(C.navy);
    doc.setFont("helvetica", "bold");
    doc.text(String(meta[i][1]), x + colW - 28, ry, { align: "right" });
  }
  y += boxH + 16;

  // ══ Status legend (full width) ══
  const legH = 46;
  ensure(legH + 8);
  setDraw(C.line);
  setFill(C.white);
  doc.setLineWidth(0.7);
  doc.roundedRect(M, y, contentW, legH, 4, 4, "FD");
  setText(C.muted);
  doc.setFont("helvetica", "bold");
  doc.setFontSize(7.5);
  doc.text("STATUS LEGEND", M + 12, y + 15);
  const legend = [
    { c: [5, 150, 105], t: "HEALTHY", d: "< 40% life used" },
    { c: [37, 99, 235], t: "MODERATE", d: "40–69% used" },
    { c: [217, 119, 6], t: "WARNING", d: "70–89% used" },
    { c: [220, 38, 38], t: "CRITICAL", d: "≥ 90% used" },
  ];
  const legColW = (contentW - 24) / legend.length;
  legend.forEach((lg, i) => {
    const lx = M + 12 + i * legColW;
    const ly = y + 32;
    setFill(lg.c);
    doc.roundedRect(lx, ly - 8, 9, 9, 2, 2, "F");
    setText(C.navy);
    doc.setFont("helvetica", "bold");
    doc.setFontSize(8);
    doc.text(lg.t, lx + 14, ly - 1);
    setText(C.muted);
    doc.setFont("helvetica", "normal");
    doc.setFontSize(7);
    doc.text(lg.d, lx + 14, ly + 8);
  });
  y += legH + 18;

  // ── Section title helper ──
  const sectionTitle = (text) => {
    ensure(30);
    doc.setFont("helvetica", "bold");
    doc.setFontSize(11);
    setText(C.navy);
    doc.text(text, M, y + 4);
    setDraw(C.teal);
    doc.setLineWidth(1.4);
    doc.line(M, y + 9, M + contentW, y + 9);
    y += 22;
  };
  const paragraph = (text, color = C.slate, size = 9) => {
    doc.setFont("helvetica", "normal");
    doc.setFontSize(size);
    setText(color);
    const lines = doc.splitTextToSize(text, contentW);
    ensure(lines.length * 12 + 4);
    doc.text(lines, M, y);
    y += lines.length * 12 + 6;
  };

  // ══ 1. Executive Summary ══
  sectionTitle("1. Executive Summary");
  const critN = counts.CRITICAL || 0;
  const warnN = counts.WARNING || 0;
  let summary = `This report presents the component life-cycle diagnostic status for the seat control actuators of the selected operator's heavy commercial vehicle, based on live telemetry from the Seat Control Unit. `;
  summary += `A total of ${rows.length} actuator${rows.length === 1 ? " was" : "s were"} assessed, accumulating ${totalOperated.toLocaleString()} operated life-cycles and ${totalActuation.toLocaleString()} logged ON/OFF actuation events. `;
  if (critN > 0) {
    summary += `${critN} component${critN > 1 ? "s require" : " requires"} immediate attention (CRITICAL)`;
    summary += warnN > 0 ? ` and ${warnN} ${warnN > 1 ? "are" : "is"} approaching end-of-life (WARNING). Prioritized corrective actions are listed in Section 6.` : `. Prioritized corrective actions are listed in Section 6.`;
  } else if (warnN > 0) {
    summary += `No critical faults were detected; however ${warnN} component${warnN > 1 ? "s are" : " is"} approaching end-of-life (WARNING) and should be scheduled for maintenance.`;
  } else {
    summary += `All monitored components are operating within healthy limits and no maintenance action is currently required.`;
  }
  paragraph(summary);

  // ══ 2. Diagnostic Summary tiles ══
  sectionTitle("2. Diagnostic Summary");
  const tiles = [
    { big: String(rows.length), lbl: "Components", rgb: C.navy },
    { big: String(counts.HEALTHY || 0), lbl: "Healthy", rgb: [5, 150, 105] },
    { big: String(counts.MODERATE || 0), lbl: "Moderate", rgb: [37, 99, 235] },
    { big: String(counts.WARNING || 0), lbl: "Warning", rgb: [217, 119, 6] },
    { big: String(counts.CRITICAL || 0), lbl: "Critical", rgb: [220, 38, 38] },
  ];
  ensure(58);
  const gap = 8;
  const tileW = (contentW - gap * (tiles.length - 1)) / tiles.length;
  tiles.forEach((t, i) => {
    const x = M + i * (tileW + gap);
    setFill(C.tileBg);
    setDraw(C.line);
    doc.setLineWidth(0.6);
    doc.roundedRect(x, y, tileW, 50, 5, 5, "FD");
    setFill(t.rgb);
    doc.rect(x, y, tileW, 3, "F");
    setText(t.rgb);
    doc.setFont("helvetica", "bold");
    doc.setFontSize(19);
    doc.text(t.big, x + tileW / 2, y + 30, { align: "center" });
    setText(C.muted);
    doc.setFont("helvetica", "normal");
    doc.setFontSize(7.5);
    doc.text(t.lbl.toUpperCase(), x + tileW / 2, y + 43, { align: "center" });
  });
  y += 50 + 14;

  // ══ 3. Full Component Diagnostic Table ══
  sectionTitle("3. Full Component Diagnostic Table");
  const LIFE_COL = 5;
  const STATUS_COL = 6;
  const compBody = rows.length
    ? rows.map((r) => [
        r.key, r.name, fmt(r.ratedLife), fmt(r.operated), fmt(r.remaining), "", r.status.label,
      ])
    : [["—", "No component lifecycle data available for this operator.", "", "", "", "", ""]];

  autoTable(doc, {
    startY: y,
    head: [["Component ID", "Actuator", "Rated", "Operated", "Rem.", "Remaining Life", "Status"]],
    body: compBody,
    margin: { left: M, right: M },
    styles: { fontSize: 8, cellPadding: 4.5, lineColor: C.line, lineWidth: 0.4, textColor: C.slate, valign: "middle" },
    headStyles: { fillColor: C.navy, textColor: C.white, fontStyle: "bold", fontSize: 7.5, halign: "left" },
    alternateRowStyles: { fillColor: C.zebra },
    columnStyles: {
      0: { font: "courier", fontSize: 7.5, cellWidth: 74 },
      2: { halign: "right", cellWidth: 34 },
      3: { halign: "right", cellWidth: 46 },
      4: { halign: "right", cellWidth: 32 },
      5: { cellWidth: 100 },
      6: { fontStyle: "bold", cellWidth: 52 },
    },
    didParseCell: (data) => {
      if (data.section === "body" && data.column.index === STATUS_COL) {
        const r = rows[data.row.index];
        if (r) data.cell.styles.textColor = r.status.rgb;
      }
    },
    didDrawCell: (data) => {
      try {
        if (data.section === "body" && data.column.index === LIFE_COL) {
          const r = rows[data.row.index];
          if (!r) return;
          const { x, y: cy, width, height } = data.cell;
          const labelW = 26; // reserved space for the "NN%" label on the right
          const bx = x + 4;
          const bw = Math.max(10, width - 8 - labelW);
          const by = cy + height / 2 - 3; // vertically centered 6pt-tall bar
          setFill(C.track);
          doc.roundedRect(bx, by, bw, 6, 2, 2, "F");
          const rem = Math.max(0, Math.min(100, r.remainingPercent || 0));
          setFill(r.status.rgb);
          doc.roundedRect(bx, by, Math.max(2.5, (bw * rem) / 100), 6, 2, 2, "F");
          setText(C.muted);
          doc.setFont("helvetica", "normal");
          doc.setFontSize(7);
          doc.text(`${rem}%`, x + width - 4, cy + height / 2 + 2.2, { align: "right" });
        }
      } catch (e) { /* keep export resilient */ }
    },
  });
  y = doc.lastAutoTable.finalY + 18;

  // ══ 4. Subsystem Breakdown ══
  // Keep the heading with its first table — start a new page when the space
  // left is too small, so the heading is never orphaned at the page foot.
  ensure(180);
  sectionTitle("4. Subsystem Breakdown");
  const groups = rows.reduce((acc, r) => {
    (acc[r.subsystem] = acc[r.subsystem] || []).push(r);
    return acc;
  }, {});
  const groupNames = Object.keys(groups);
  if (groupNames.length === 0) {
    paragraph("No subsystem data available.");
  } else {
    groupNames.forEach((groupName, gi) => {
      ensure(46);
      doc.setFont("helvetica", "bold");
      doc.setFontSize(9.5);
      setText(C.navy);
      doc.text(`4.${gi + 1}  ${groupName}`, M, y + 4);
      y += 12;
      const gRows = groups[groupName];
      autoTable(doc, {
        startY: y,
        head: [["Actuator", "ID", "Operated", "Remaining", "Status"]],
        body: gRows.map((r) => [
          r.name, r.key, `${fmt(r.operated)} / ${fmt(r.ratedLife)}`,
          `${fmt(r.remaining)} (${r.remainingPercent != null ? r.remainingPercent + "%" : "—"})`,
          r.status.label,
        ]),
        margin: { left: M, right: M },
        styles: { fontSize: 8, cellPadding: 3.5, lineColor: C.line, lineWidth: 0.4, textColor: C.slate },
        headStyles: { fillColor: C.headBg, textColor: C.navy, fontStyle: "bold", fontSize: 7.5 },
        alternateRowStyles: { fillColor: C.zebra },
        columnStyles: { 1: { font: "courier", fontSize: 7.5 }, 4: { fontStyle: "bold" } },
        didParseCell: (data) => {
          if (data.section === "body" && data.column.index === 4) {
            const r = gRows[data.row.index];
            if (r) data.cell.styles.textColor = r.status.rgb;
          }
        },
      });
      y = doc.lastAutoTable.finalY + 12;
    });
  }

  // ══ 5. Actuation Cycle Summary ══
  sectionTitle("5. Actuation Cycle Summary (Live Seat Stats)");
  autoTable(doc, {
    startY: y,
    head: [["Subsystem", "Actuator", "ON", "OFF", "Total"]],
    body: actuationRows.length
      ? actuationRows.map((r) => [r[0], r[1], String(r[2]), String(r[3]), String(r[4])])
      : [["—", "No live actuation stats available.", "", "", ""]],
    foot: actuationRows.length ? [["", "Total actuation events", "", "", String(totalActuation)]] : undefined,
    margin: { left: M, right: M },
    styles: { fontSize: 8, cellPadding: 4, lineColor: C.line, lineWidth: 0.4, textColor: C.slate },
    headStyles: { fillColor: C.headBg, textColor: C.navy, fontStyle: "bold", fontSize: 7.5 },
    footStyles: { fillColor: C.tileBg, textColor: C.navy, fontStyle: "bold", fontSize: 8 },
    alternateRowStyles: { fillColor: C.zebra },
    columnStyles: { 2: { halign: "right" }, 3: { halign: "right" }, 4: { halign: "right" } },
  });
  y = doc.lastAutoTable.finalY + 18;

  // ══ 6. Recommended Actions ══
  sectionTitle("6. Recommended Maintenance Actions");
  const actionRows = buildActions(rows);
  if (actionRows.length === 0) {
    paragraph("No immediate maintenance actions are required. All components are within healthy operating limits. Recommend automated alert at 20% remaining-life threshold.");
  } else {
    autoTable(doc, {
      startY: y,
      head: [["Priority", "Component", "Severity", "Recommended Action"]],
      body: actionRows,
      margin: { left: M, right: M },
      styles: { fontSize: 8, cellPadding: 4.5, lineColor: C.line, lineWidth: 0.4, textColor: C.slate, valign: "middle" },
      headStyles: { fillColor: C.navy, textColor: C.white, fontStyle: "bold", fontSize: 7.5 },
      alternateRowStyles: { fillColor: C.zebra },
      columnStyles: {
        0: { cellWidth: 74, fontStyle: "bold" },
        1: { cellWidth: 120 },
        2: { cellWidth: 56, fontStyle: "bold" },
        3: { cellWidth: "auto" },
      },
      didParseCell: (data) => {
        if (data.section === "body" && data.column.index === 2) {
          const st = statusFor(
            data.cell.raw === "CRITICAL" ? 95 : data.cell.raw === "WARNING" ? 75 : 50
          );
          data.cell.styles.textColor = st.rgb;
        }
      },
    });
    y = doc.lastAutoTable.finalY + 8;
    paragraph("Recommend configuring automated alerts at a 20% remaining-life threshold to enable predictive replacement.", C.muted, 8);
  }

  // ══ Sign-off block ══
  ensure(64);
  y += 4;
  const sigW = (contentW - 24) / 3;
  const sigs = [
    ["Generated by", "Smart Seat Control System", "(automated)"],
    ["Reviewed by", "", "Maintenance Technician"],
    ["Approved by", "", "Fleet Supervisor"],
  ];
  sigs.forEach((s, i) => {
    const x = M + i * (sigW + 12);
    setText(C.muted);
    doc.setFont("helvetica", "bold");
    doc.setFontSize(7.5);
    doc.text(String(s[0]).toUpperCase(), x, y);
    setDraw(C.faint);
    doc.setLineWidth(0.6);
    doc.line(x, y + 30, x + sigW, y + 30);
    if (s[1]) {
      setText(C.navy);
      doc.setFont("helvetica", "bold");
      doc.setFontSize(8.5);
      doc.text(s[1], x, y + 27);
    }
    setText(C.faint);
    doc.setFont("helvetica", "normal");
    doc.setFontSize(7);
    doc.text(s[2], x, y + 40);
    doc.text("Date: ____________________", x, y + 52);
  });
  y += 62;

  // ══ Disclaimer ══
  // Set the font BEFORE wrapping so line count matches what is drawn, and size
  // the box from the real line height with top-anchored text so nothing spills.
  const discFont = 8;
  const discLHF = 1.35;
  const discLineStep = discFont * discLHF; // ≈ 10.1pt per line
  const discTopPad = 10;
  const discBotPad = 9;
  doc.setFont("helvetica", "normal");
  doc.setFontSize(discFont);
  const discLines = doc.splitTextToSize(
    "Disclaimer: This report is generated from live Operator Dashboard telemetry at the time of export. Values reflect the most recent data received from the Seat Control Unit and may change as new events are logged. This document is confidential and intended for internal maintenance use only.",
    contentW - 24
  );
  const discH = discTopPad + discLines.length * discLineStep + discBotPad;
  ensure(discH + 6);
  setFill(C.tileBg);
  setDraw(C.line);
  doc.setLineWidth(0.5);
  doc.roundedRect(M, y, contentW, discH, 4, 4, "FD");
  setText(C.muted);
  doc.setLineHeightFactor(discLHF);
  doc.text(discLines, M + 12, y + discTopPad, { baseline: "top" });
  doc.setLineHeightFactor(1.15); // restore default for anything drawn after

  // ══ Running header + footer on every page ══
  const pageCount = doc.internal.getNumberOfPages();
  for (let p = 1; p <= pageCount; p++) {
    doc.setPage(p);
    if (p > 1) {
      setText(C.muted);
      doc.setFont("helvetica", "bold");
      doc.setFontSize(7.5);
      doc.text("Component Life-Cycle Diagnostic Report", M, 30);
      setText(C.faint);
      doc.setFont("helvetica", "normal");
      doc.text(rid, pageW - M, 30, { align: "right" });
      setDraw(C.line);
      doc.setLineWidth(0.5);
      doc.line(M, 38, pageW - M, 38);
    }
    setDraw(C.line);
    doc.setLineWidth(0.5);
    doc.line(M, pageH - 30, pageW - M, pageH - 30);
    setText(C.faint);
    doc.setFont("helvetica", "normal");
    doc.setFontSize(7);
    doc.text("Smart Seat Control System  ·  Confidential – Internal Use", M, pageH - 18);
    doc.text(`${dateStr}`, pageW / 2, pageH - 18, { align: "center" });
    doc.text(`Page ${p} of ${pageCount}`, pageW - M, pageH - 18, { align: "right" });
  }

  const safeName = String(userDetails?.name || "operator").replace(/[^a-z0-9]+/gi, "_");
  const fileStamp = now.toISOString().slice(0, 10);
  doc.save(`SSCS_Diagnostic_Report_${safeName}_${fileStamp}.pdf`);
}

// ── Public entry point ──
export function exportDiagnosticReport(payload = {}) {
  try {
    generatePdf(payload);
  } catch (err) {
    console.error("PDF export failed:", err);
    throw err;
  }
}

export default exportDiagnosticReport;
