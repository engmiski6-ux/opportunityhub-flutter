import { getApps, initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

if (getApps().length === 0) initializeApp();
const db = getFirestore();

const allowedPermissions = new Set([
  "publishJobs",
  "publishInternships",
  "publishScholarships",
  "publishOnlineTraining",
  "editOpportunities",
  "deleteOpportunities",
  "manageApplicants",
  "manageUsers",
  "viewReports",
]);

export const setUserPermission = onCall(async (request) => {
  if (request.auth?.token.admin !== true) {
    throw new HttpsError("permission-denied", "Administrator claim required.");
  }
  const { userId, permission, enabled } = request.data as {
    userId?: unknown;
    permission?: unknown;
    enabled?: unknown;
  };
  if (
    typeof userId !== "string" ||
    typeof permission !== "string" ||
    typeof enabled !== "boolean" ||
    !allowedPermissions.has(permission)
  ) {
    throw new HttpsError("invalid-argument", "Invalid permission update.");
  }
  const userRef = db.collection("users").doc(userId);
  const permissionRef = db.collection("permissions").doc(userId);
  const historyRef = db.collection("permissionHistory").doc();
  await db.runTransaction(async (transaction) => {
    const user = await transaction.get(userRef);
    if (!user.exists || user.data()?.role !== "employer") {
      throw new HttpsError("failed-precondition", "Target must be an employer account.");
    }
    const currentPermissions = (await transaction.get(permissionRef)).data() ?? {};
    const previousValue = currentPermissions[permission] === true;
    transaction.set(
      permissionRef,
      {
        [permission]: enabled,
        updatedAt: FieldValue.serverTimestamp(),
        updatedBy: request.auth!.uid,
      },
      { merge: true },
    );
    transaction.create(historyRef, {
      targetId: userId,
      permission,
      previousValue,
      newValue: enabled,
      actorId: request.auth!.uid,
      createdAt: FieldValue.serverTimestamp(),
    });
    transaction.create(db.collection("activityLogs").doc(), {
      action: "permission_updated",
      actorId: request.auth!.uid,
      targetId: userId,
      permission,
      createdAt: FieldValue.serverTimestamp(),
    });
  });
  return { success: true };
});

export const setUserAccountStatus = onCall(async (request) => {
  if (request.auth?.token.admin !== true) {
    throw new HttpsError("permission-denied", "Administrator claim required.");
  }
  const { userId, disabled } = request.data as {
    userId?: unknown;
    disabled?: unknown;
  };
  if (typeof userId !== "string" || typeof disabled !== "boolean") {
    throw new HttpsError("invalid-argument", "Invalid account status update.");
  }
  const userRef = db.collection("users").doc(userId);
  const userSnapshot = await userRef.get();
  if (!userSnapshot.exists || userSnapshot.data()?.role === "admin") {
    throw new HttpsError("failed-precondition", "Target account is unavailable.");
  }
  await getAuth().updateUser(userId, { disabled });
  await db.runTransaction(async (transaction) => {
    transaction.update(userRef, {
      disabled,
      updatedAt: FieldValue.serverTimestamp(),
    });
    transaction.create(db.collection("activityLogs").doc(), {
      action: disabled ? "account_disabled" : "account_enabled",
      actorId: request.auth!.uid,
      targetId: userId,
      createdAt: FieldValue.serverTimestamp(),
    });
  });
  return { success: true };
});

export const notifyApplicantOfStatusChange = onDocumentUpdated(
  "applications/{applicationId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after || before.status === after.status) return;
    const userId = after.applicantId;
    if (typeof userId !== "string") return;
    const notificationId = `${event.params.applicationId}_${after.status}`;
    const notificationRef = db.collection("notifications").doc(notificationId);
    const notification = {
      userId,
      title: "Application status updated",
      body: `Your application status changed to ${after.status}.`,
      opportunityId: after.opportunityId,
      createdAt: FieldValue.serverTimestamp(),
    };
    await notificationRef.set(notification, { merge: true });
    const user = await db.collection("users").doc(userId).get();
    const tokens = (user.data()?.fcmTokens ?? []) as string[];
    if (tokens.length > 0) {
      await getMessaging().sendEachForMulticast({
        tokens,
        notification: { title: notification.title, body: notification.body },
        data: {
          applicationId: event.params.applicationId,
          status: String(after.status),
        },
      });
    }
  },
);
