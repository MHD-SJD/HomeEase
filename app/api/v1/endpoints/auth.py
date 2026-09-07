from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.core.security import verify_password, get_password_hash, create_access_token, decode_token
from app.models.user import User, UserRole
from app.models.provider import ProviderProfile, VerificationStatus
from app.schemas.user import UserCreate, UserLogin, Token, UserOut, ProviderVerificationUpload

router = APIRouter(prefix="/auth", tags=["Authentication & User Management"])
security_scheme = HTTPBearer()


async def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security_scheme),
    db: AsyncSession = Depends(get_db),
) -> User:
    token = credentials.credentials
    payload = decode_token(token)
    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid auth token payload")

    res = await db.execute(select(User).where(User.id == user_id))
    user = res.scalar_one_or_none()
    if not user or not user.is_active:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User account inactive or not found")
    return user


@router.post("/register", response_model=UserOut, status_code=status.HTTP_217_CREATED if hasattr(status, 'HTTP_217_CREATED') else 201)
async def register_user(user_in: UserCreate, db: AsyncSession = Depends(get_db)):
    """
    Registers a new user (Customer, ServiceProvider, or Caregiver).
    """
    res = await db.execute(select(User).where(User.email == user_in.email.lower()))
    if res.scalar_one_or_none():
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Email is already registered")

    user = User(
        email=user_in.email.lower(),
        hashed_password=get_password_hash(user_in.password),
        full_name=user_in.full_name,
        phone=user_in.phone,
        role=user_in.role,
        street_no=user_in.street_no,
        city=user_in.city,
        hometown=user_in.hometown,
        full_address=user_in.full_address,
        latitude=user_in.latitude or 6.9271,
        longitude=user_in.longitude or 79.8612,
        is_verified=(user_in.role == UserRole.CUSTOMER),  # Customers verified by default
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)

    # If role is ServiceProvider or Caregiver, auto-create ProviderProfile in PENDING_VERIFICATION state
    if user.role in [UserRole.SERVICE_PROVIDER, UserRole.CAREGIVER]:
        profile = ProviderProfile(
            user_id=user.id,
            role_title="Senior Service Specialist" if user.role == UserRole.SERVICE_PROVIDER else "Healthcare Caregiver",
            category="Home Care" if user.role == UserRole.CAREGIVER else "Home Cleaning",
            verification_status=VerificationStatus.PENDING_VERIFICATION,
        )
        db.add(profile)
        await db.commit()

    return user


@router.post("/login", response_model=Token)
async def login_user(login_in: UserLogin, db: AsyncSession = Depends(get_db)):
    """
    Authenticates user and returns JWT token with role information.
    """
    res = await db.execute(select(User).where(User.email == login_in.email.lower()))
    user = res.scalar_one_or_none()

    if not user or not verify_password(login_in.password, user.hashed_password):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid email or password")

    access_token = create_access_token(subject=user.id)
    return Token(
        access_token=access_token,
        token_type="bearer",
        role=user.role.value,
        full_name=user.full_name,
    )


@router.get("/me", response_model=UserOut)
async def get_current_user_profile(current_user: User = Depends(get_current_user)):
    """
    Returns current authenticated user profile details.
    """
    return current_user


@router.post("/upload-verification-docs")
async def upload_provider_verification_documents(
    doc_in: ProviderVerificationUpload,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Submit NIC & Police Report verification documents for Service Providers & Caregivers.
    """
    if current_user.role not in [UserRole.SERVICE_PROVIDER, UserRole.CAREGIVER]:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Only service providers or caregivers can submit verification documents")

    res = await db.execute(select(ProviderProfile).where(ProviderProfile.user_id == current_user.id))
    profile = res.scalar_one_or_none()

    if not profile:
        profile = ProviderProfile(user_id=current_user.id, role_title=doc_in.role_title, category=doc_in.category)
        db.add(profile)

    profile.nic_document_url = doc_in.nic_document_url
    profile.police_report_url = doc_in.police_report_url
    profile.category = doc_in.category
    profile.role_title = doc_in.role_title
    profile.bio = doc_in.bio
    profile.experience_years = doc_in.experience_years
    profile.hourly_rate = doc_in.hourly_rate
    profile.verification_status = VerificationStatus.PENDING_VERIFICATION

    await db.commit()
    return {"message": "Verification documents uploaded successfully. Your account is pending Admin approval.", "status": "PENDING_VERIFICATION"}
