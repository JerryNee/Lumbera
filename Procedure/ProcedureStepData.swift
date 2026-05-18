import SwiftUI

struct ProcedureStep: Identifiable {
    let id = UUID()
    let number: Int
    let title: String
    let description: String
    let detail: String
    let icon: String
    let color: Color
}

let procedureSteps: [ProcedureStep] = [
    ProcedureStep(
        number: 1,
        title: "Patient Consent & Preparation",
        description: "Explain the procedure, risks, and obtain informed consent.",
        detail: "Discuss the indication for LP with the patient. Explain the procedure step-by-step, including potential complications such as post-dural puncture headache, bleeding, infection, and nerve damage. Answer any questions and obtain written informed consent.",
        icon: "doc.text.fill",
        color: Color(hex: "007AFF")
    ),
    ProcedureStep(
        number: 2,
        title: "Patient Positioning",
        description: "Place patient in lateral decubitus or seated position with maximal spinal flexion.",
        detail: "The lateral decubitus (fetal) position is preferred for opening pressure measurement. Ask the patient to curl into a ball: chin to chest, knees to abdomen, and back arched toward the operator. This opens the interspinous spaces maximally. Alternatively, the seated position with the patient leaning forward over a table can be used when landmarks are difficult to palpate.",
        icon: "figure.roll",
        color: Color(hex: "5E5CE6")
    ),
    ProcedureStep(
        number: 3,
        title: "Landmark Identification",
        description: "Palpate iliac crests to locate Tuffier's line and the L3/L4 interspace.",
        detail: "Place your hands on the patient's iliac crests and draw an imaginary line between the highest points (Tuffier's line). This line typically crosses the L4 spinous process or the L3/L4 interspace. Palpate the spinous processes to confirm the L3/L4 or L4/L5 interspace. Mark the insertion site with a skin indentation or surgical marker.",
        icon: "hand.point.up.fill",
        color: Color(hex: "30D158")
    ),
    ProcedureStep(
        number: 4,
        title: "Sterile Preparation",
        description: "Don sterile gloves, prepare the field with antiseptic, and drape the patient.",
        detail: "Open the LP tray using sterile technique. Don sterile gloves. Clean the insertion site with chlorhexidine or povidone-iodine in concentric circles, moving outward from the marked site. Allow the antiseptic to dry completely. Apply sterile drapes to create a sterile field around the insertion site.",
        icon: "hand.raised.fill",
        color: Color(hex: "64D2FF")
    ),
    ProcedureStep(
        number: 5,
        title: "Local Anesthesia",
        description: "Infiltrate the skin and subcutaneous tissue with 1% lidocaine.",
        detail: "Draw up 1% lidocaine with a 25-gauge needle. Create a skin wheal at the insertion site. Then advance the needle deeper, infiltrating the subcutaneous tissue, interspinous ligament, and periosteum along the anticipated needle trajectory. Allow 1-2 minutes for the anesthetic to take effect before proceeding.",
        icon: "syringe.fill",
        color: Color(hex: "FF9F0A")
    ),
    ProcedureStep(
        number: 6,
        title: "Needle Insertion",
        description: "Insert the spinal needle with stylet, directed slightly cephalad toward the umbilicus.",
        detail: "Using a 20- or 22-gauge spinal needle with stylet in place, insert at the marked site. Direct the needle slightly cephalad (toward the umbilicus) and parallel to the bed. Advance slowly and steadily. The needle will pass through: skin, subcutaneous tissue, supraspinous ligament, interspinous ligament, and ligamentum flavum. You will feel a characteristic 'pop' or loss of resistance as the needle penetrates the dura mater.",
        icon: "arrow.down.to.line",
        color: Color(hex: "FF453A")
    ),
    ProcedureStep(
        number: 7,
        title: "Confirm CSF Flow",
        description: "Remove the stylet and observe for CSF dripping from the needle hub.",
        detail: "After feeling the characteristic 'pop' of dural penetration, remove the stylet slowly. Clear CSF should begin dripping from the hub of the needle. If no CSF appears, rotate the needle 90 degrees (the bevel may be against a nerve root). If still no flow, replace the stylet and advance 1-2mm further before rechecking.",
        icon: "drop.fill",
        color: Color(hex: "30D158")
    ),
    ProcedureStep(
        number: 8,
        title: "Opening Pressure",
        description: "Attach the manometer and measure the opening pressure.",
        detail: "If indicated, attach a three-way stopcock and manometer to the needle hub. Ensure the patient's legs are extended (if in lateral decubitus) for an accurate reading. Normal opening pressure is 6-25 cmH₂O in adults (values 20-25 may be borderline). Record the pressure before collecting CSF samples. Elevated pressure (>25 cmH₂O) may indicate increased intracranial pressure.",
        icon: "gauge.with.dots.needle.33percent",
        color: Color(hex: "FFD60A")
    ),
    ProcedureStep(
        number: 9,
        title: "CSF Collection",
        description: "Collect CSF into numbered tubes (typically 4 tubes, 1-2 mL each).",
        detail: "Collect CSF by passive dripping into sequentially numbered sterile tubes:\n\nTube 1: Cell count and differential\nTube 2: Protein and glucose\nTube 3: Microbiology (Gram stain, culture)\nTube 4: Special studies (cytology, oligoclonal bands)\n\nCollect 1-2 mL per tube. Comparing cell counts between Tube 1 and Tube 4 helps distinguish traumatic tap from true subarachnoid hemorrhage.",
        icon: "testtube.2",
        color: Color(hex: "64D2FF")
    ),
    ProcedureStep(
        number: 10,
        title: "Needle Removal",
        description: "Replace the stylet and withdraw the needle smoothly.",
        detail: "Replace the stylet before withdrawing the needle. This is believed to reduce the incidence of post-dural puncture headache by preventing arachnoid tissue from being drawn into the epidural space. Withdraw the needle in a single smooth motion. Apply firm pressure with sterile gauze to the puncture site.",
        icon: "arrow.up.to.line",
        color: Color(hex: "5E5CE6")
    ),
    ProcedureStep(
        number: 11,
        title: "Post-Procedure Care",
        description: "Apply bandage, document the procedure, and monitor the patient.",
        detail: "Apply a sterile adhesive bandage to the puncture site. Document the procedure including: indication, consent, patient position, interspace used, needle gauge, number of attempts, opening pressure, CSF appearance, volume collected, and any complications. Instruct the patient to remain flat for 1-2 hours (though evidence for this is debated). Monitor for post-procedure headache, which may indicate a CSF leak.",
        icon: "bandage.fill",
        color: Color(hex: "007AFF")
    )
]
